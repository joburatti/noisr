package io.github.joburatti.noisr

import com.ryanheise.audioservice.AudioServiceActivity

// Shares its Flutter engine with audio_service's media service, so that
// playback outlives the activity
class MainActivity : AudioServiceActivity()
