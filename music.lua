local Music = {}

local SAMPLE_RATE = 44100
local LOOP_SECONDS = 32
local NUM_SAMPLES = SAMPLE_RATE * LOOP_SECONDS

local CHORDS = {
    {146.83, 174.61, 220.00, 293.66},  -- Dm7
    {130.81, 164.81, 196.00, 246.94},  -- Cmaj7
    {116.54, 146.83, 174.61, 220.00},  -- Am7
    {123.47, 155.56, 185.00, 233.08},  -- Bmb5/Bb
}

local ARP_NOTES = {
    {293.66, 349.23, 440.00, 349.23, 293.66, 261.63},
    {261.63, 329.63, 392.00, 329.63, 261.63, 246.94},
    {220.00, 293.66, 349.23, 293.66, 220.00, 261.63},
    {246.94, 311.13, 369.99, 311.13, 246.94, 233.08},
}

local source

local function generateSamples()
    local data = love.sound.newSoundData(NUM_SAMPLES, SAMPLE_RATE, 16, 1)
    local chordLen = NUM_SAMPLES / #CHORDS
    local fadeLen = SAMPLE_RATE * 1.5

    local arpNoteLen = chordLen / 6
    local arpFade = math.floor(arpNoteLen * 0.15)

    for i = 0, NUM_SAMPLES - 1 do
        local chordIdx = math.floor(i / chordLen) + 1
        local chord = CHORDS[chordIdx]
        local arp = ARP_NOTES[chordIdx]

        local posInChord = i - (chordIdx - 1) * chordLen
        local env = 1.0
        if posInChord < fadeLen then
            env = posInChord / fadeLen
        elseif posInChord > chordLen - fadeLen then
            env = (chordLen - posInChord) / fadeLen
        end

        local t = i / SAMPLE_RATE
        local pad = 0
        for _, freq in ipairs(chord) do
            pad = pad + math.sin(2 * math.pi * freq * t) * 0.12
            pad = pad + math.sin(2 * math.pi * freq * 2.001 * t) * 0.03
        end
        pad = pad * env

        local arpIdx = math.floor(posInChord / arpNoteLen) + 1
        if arpIdx > #arp then arpIdx = #arp end
        local arpFreq = arp[arpIdx]
        local posInNote = posInChord - (arpIdx - 1) * arpNoteLen
        local arpEnv = 1.0
        if posInNote < arpFade then
            arpEnv = posInNote / arpFade
        end
        local decay = math.exp(-posInNote / (SAMPLE_RATE * 1.2))
        local arpSig = math.sin(2 * math.pi * arpFreq * t) * 0.06 * decay * arpEnv

        local sample = pad + arpSig
        sample = math.max(-1, math.min(1, sample))
        data:setSample(i, sample)
    end

    return data
end

function Music.start()
    if source then return end
    local data = generateSamples()
    source = love.audio.newSource(data)
    source:setLooping(true)
    source:setVolume(0.5)
    source:play()
end

function Music.setVolume(v)
    if source then source:setVolume(v) end
end

function Music.stop()
    if source then
        source:stop()
        source = nil
    end
end

return Music
