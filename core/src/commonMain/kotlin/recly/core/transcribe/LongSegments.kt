package recly.core.transcribe

/**
 * docs/08 "Result files": a segment with word timings runs no longer than [MAX_SEC]. Some providers return a whole
 * speaker turn as one segment, and a speaker who does not pause would be one segment however long they talk — which
 * the readers' paragraphs and the transcript file's lines cannot bound, because both break only between segments.
 *
 * Pure, and applied once, where the transcript is written ([TranscriptNormalizer.normalize]). Nothing is invented:
 * the pieces share out the segment's own words and take their text from its own text, so a segment whose words
 * cannot be placed in its text stays whole.
 */
internal object LongSegments {
    const val MAX_SEC: Double = 30.0

    /** `.` `?` `!` `…` and their full-width, Arabic, Devanagari and Urdu counterparts. */
    private const val SENTENCE_ENDS = ".?!…。？！؟।۔"

    /** What may follow the mark that ends a sentence and still belong to it. */
    private const val CLOSERS = "\"'”’»)]」』）】"

    fun cut(segments: List<SttSegment>): List<SttSegment> = segments.flatMap(::cut)

    /**
     * [segment] as pieces of at most [MAX_SEC], each ending after the last word that ends a sentence and still fits,
     * or after the last word that fits when no sentence ends there. A single word longer than that stays one piece.
     */
    fun cut(segment: SttSegment): List<SttSegment> {
        val words = segment.words.orEmpty()
        if (segment.end - segment.start <= MAX_SEC || words.size < 2) return listOf(segment)
        // A provider that left a word without a time wrote zero there: no cut can be told from such a list.
        if (words.zipWithNext().any { (word, next) -> next.start < word.start }) return listOf(segment)
        val at = positions(segment.text, words) ?: return listOf(segment)

        // The word each piece starts with, and the latest word that follows the end of a sentence.
        val firsts = mutableListOf(0)
        var sentence = 0
        for (i in 1..words.lastIndex) {
            if (endsSentence(segment.text, at[i - 1], at[i])) sentence = i
            while (firsts.last() < i && words[i].end - words[firsts.last()].start > MAX_SEC) {
                firsts += if (sentence > firsts.last()) sentence else i
            }
        }
        if (firsts.size == 1) return listOf(segment)
        return firsts.mapIndexed { index, first ->
            val next = firsts.getOrNull(index + 1)
            val piece = words.subList(first, next ?: words.size)
            SttSegment(
                start = if (index == 0) segment.start else piece.first().start,
                end = if (next == null) segment.end else piece.last().end,
                speaker = segment.speaker,
                text = segment.text.substring(if (index == 0) 0 else at[first], next?.let { at[it] } ?: segment.text.length).trim(),
                words = piece.toList(),
            )
        }
    }

    /** Where each of [words] starts in [text], in order — null when one of them is not there. */
    private fun positions(text: String, words: List<SttWord>): IntArray? {
        val at = IntArray(words.size)
        var cursor = 0
        words.forEachIndexed { index, word ->
            val spoken = word.text.trim()
            val found = text.indexOf(spoken, cursor)
            if (found < 0) return null
            at[index] = found
            cursor = found + spoken.length
        }
        return at
    }

    /** Whether [text] from one word's start [from] to the next word's start [to] ends a sentence. */
    private fun endsSentence(text: String, from: Int, to: Int): Boolean {
        val last = text.substring(from, to).trimEnd().trimEnd { it in CLOSERS }.lastOrNull() ?: return false
        return last in SENTENCE_ENDS
    }
}
