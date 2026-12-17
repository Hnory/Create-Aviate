#version 150

// the rangefinder's second eye. the picture is drawn once; this lays a second copy of it over the first, half and half,
// with every pixel slid sideways by how far away it is. whatever sits at the range the wheel is set to lands on itself

uniform sampler2D Sampler0;   // the picture
uniform sampler2D Sampler1;   // its depth
uniform float Near;
uniform float Far;
uniform float Slide;          // how far a thing at half the range would slide, as a share of the screen's width
uniform float Trim;           // how far out of true the instrument is, as a share of the range it reads
uniform float Range;          // the range on the wheel, blocks
uniform vec4 Cut;             // x: 0 the ghost, 1 the inverted, 2 the split. yz: the cut's normal. w: how wide the screen is for its height
uniform vec4 Window;          // the square the instrument shows, as shares of the screen: left, bottom, right, top

in vec2 at;
out vec4 fragColor;

float blocksAway(vec2 uv) {
    float z = texture(Sampler1, uv).r * 2.0 - 1.0;
    return 2.0 * Near * Far / (Far + Near - z * (Far - Near));
}

// the second eye sits to one side, a set share of Range away, so a thing d blocks off slides by Slide * Range / d,
// less the Slide the wheel takes back out: a thing at Range does not slide at all
float slid(vec2 uv) {
    return Slide * (Range / blocksAway(uv) - 1.0 + Trim);
}

// the other eye's picture at this spot: which of this eye's pixels lands here, guessed from this pixel's depth, then again from each guess's
vec3 otherEye(vec2 spot) {
    float first = slid(spot);
    float second = slid(vec2(spot.x + first, spot.y));
    float third = slid(vec2(spot.x + second, spot.y));
    float off = third;
    if (abs(third - second) > 0.0005) {
        // the guesses will not settle: this is ground the near thing hid from the first eye and not from the second.
        // nobody drew it, so it gets whichever guess is the farther away, which is what would have been behind
        off = slid(vec2(spot.x + first, spot.y)) < slid(vec2(spot.x + second, spot.y)) ? first : second;
    }

    return texture(Sampler0, vec2(clamp(spot.x + off, Window.x, Window.z), clamp(spot.y, Window.y, Window.w))).rgb;
}

void main() {
    vec4 here = texture(Sampler0, at);
    if (at.x < Window.x || at.x > Window.z || at.y < Window.y || at.y > Window.w) {
        fragColor = here;
        return;
    }

    if (Cut.x < 0.5) {
        // the ghost: one over the other, half and half
        fragColor = vec4(mix(here.rgb, otherEye(at), 0.5), 1.0);
        return;
    }

    // a line through the middle. this eye's picture one side of it, the other eye's the other side, and the line itself dark
    vec2 across = vec2((at.x - 0.5) * Cut.w, at.y - 0.5);
    float side = dot(across, Cut.yz);
    vec2 spot = at;
    if (Cut.x < 1.5) {
        // inverted: the other eye's picture is shown mirrored in the line, so a thing standing across it meets its own reflection there
        vec2 mirrored = across - 2.0 * side * Cut.yz;
        spot = vec2(mirrored.x / Cut.w + 0.5, mirrored.y + 0.5);
    }

    vec3 shown = side > 0.0 ? here.rgb : otherEye(spot);
    fragColor = vec4(abs(side) < 0.0015 ? shown * 0.35 : shown, 1.0);
}
