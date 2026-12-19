// Nothing to draw: this layer only keeps Gloamwater moving (slower) while the window has no focus.
// The world layer pauses without the focus; this one does not, so the frames go on at its fps.
float4 overlay(float2 px) { return term(px); }
