package recly.core.transcribe

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue

/** docs/08 "Result files": a segment with word timings runs no longer than 30 seconds. */
class LongSegmentsTest {
    /** [texts], one second each and back to back, as one segment whose text is [joined]. */
    private fun segment(texts: List<String>, joined: String = texts.joinToString(" "), speaker: String? = "A") = SttSegment(
        start = 0.0,
        end = texts.size.toDouble(),
        speaker = speaker,
        text = joined,
        words = texts.mapIndexed { index, text -> SttWord(index.toDouble(), index + 1.0, text) },
    )

    /** [count] one-second words, every [sentence]th one ending a sentence. */
    private fun words(count: Int, sentence: Int, end: String = "."): List<String> =
        (1..count).map { if (it % sentence == 0) "w$it$end" else "w$it" }

    @Test
    fun `a segment within the limit is left as it is`() {
        val segment = segment(words(30, sentence = 5))

        assertEquals(listOf(segment), LongSegments.cut(segment))
    }

    @Test
    fun `a long segment is cut after the last sentence that fits`() {
        // Sentences of eight seconds: three fit thirty seconds, a fourth does not.
        val segment = segment(words(72, sentence = 8))

        val pieces = LongSegments.cut(segment)

        assertEquals(listOf(0.0, 24.0, 48.0), pieces.map { it.start })
        assertEquals(listOf(24.0, 48.0, 72.0), pieces.map { it.end })
        assertTrue(pieces.all { it.text.endsWith(".") && it.speaker == "A" })
        assertEquals("w1 w2 w3 w4 w5 w6 w7 w8. w9", pieces[0].text.take(27))
        assertEquals(segment.text, pieces.joinToString(" ") { it.text })
        assertEquals(segment.words, pieces.flatMap { it.words!! })
    }

    @Test
    fun `with no sentence to end on it is cut after the last word that fits`() {
        val segment = segment(words(70, sentence = 1000))

        val pieces = LongSegments.cut(segment)

        assertEquals(listOf(30, 30, 10), pieces.map { it.words!!.size })
        assertEquals(listOf(30.0, 60.0, 70.0), pieces.map { it.end })
        assertEquals(segment.text, pieces.joinToString(" ") { it.text })
    }

    @Test
    fun `a sentence longer than the limit is cut inside, and the next cut is a sentence end again`() {
        // One sentence of forty seconds, then sentences of five.
        val texts = (1..40).map { if (it == 40) "long$it." else "long$it" } + words(30, sentence = 5)
        val segment = segment(texts)

        val pieces = LongSegments.cut(segment)

        assertEquals(listOf(30.0, 60.0, 70.0), pieces.map { it.end })
        assertTrue(pieces[1].text.startsWith("long31") && pieces[1].text.endsWith("w20."))
    }

    @Test
    fun `punctuation the provider keeps out of the words stays in the text`() {
        // Speechmatics and Rev AI: the words carry no punctuation, the text does.
        val texts = (1..40).map { "w$it" }
        val joined = texts.chunked(10).joinToString(" ") { it.joinToString(" ") + "?" }

        val pieces = LongSegments.cut(segment(texts, joined))

        assertEquals(listOf(30, 10), pieces.map { it.words!!.size })
        assertTrue(pieces[0].text.endsWith("w30?"))
        assertEquals("w31 w32 w33 w34 w35 w36 w37 w38 w39 w40?", pieces[1].text)
    }

    @Test
    fun `a closing quote after the full stop still ends the sentence`() {
        val texts = (1..40).map { if (it == 20) "w$it.\"" else "w$it" }

        val pieces = LongSegments.cut(segment(texts))

        assertEquals(listOf(20.0, 40.0), pieces.map { it.end })
    }

    @Test
    fun `text written without spaces is cut at its own full stop`() {
        val texts = (1..40).map { if (it % 10 == 0) "終。" else "話" }

        val pieces = LongSegments.cut(segment(texts, texts.joinToString("")))

        assertEquals(listOf(30.0, 40.0), pieces.map { it.end })
        assertEquals(texts.take(30).joinToString(""), pieces[0].text)
        assertEquals(texts.drop(30).joinToString(""), pieces[1].text)
    }

    @Test
    fun `a segment without word timings stays whole`() {
        val segment = SttSegment(0.0, 600.0, "A", "ten minutes and no words")

        assertEquals(listOf(segment), LongSegments.cut(segment))
    }

    @Test
    fun `a segment whose words are not in its text stays whole`() {
        val segment = segment(words(40, sentence = 5), joined = "what the provider wrote instead")

        assertEquals(listOf(segment), LongSegments.cut(segment))
    }

    @Test
    fun `words without times stay in one segment`() {
        // Rev AI leaves a word it could not time at zero.
        val timed = segment(words(40, sentence = 5))
        val segment = timed.copy(words = timed.words!!.mapIndexed { index, word -> if (index == 20) word.copy(start = 0.0, end = 0.0) else word })

        assertEquals(listOf(segment), LongSegments.cut(segment))
    }

    @Test
    fun `segments around a long one are untouched`() {
        val short = SttSegment(100.0, 103.0, "B", "short")
        val long = segment(words(40, sentence = 5))

        val pieces = LongSegments.cut(listOf(long, short))

        assertEquals(3, pieces.size)
        assertEquals(short, pieces.last())
    }
}
