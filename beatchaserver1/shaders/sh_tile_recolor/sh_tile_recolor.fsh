// swaps the 4 colours default_tiles is drawn in for the player's chosen ones (see o_editor).
// keep these in sync with EDITOR_DEFAULT_COLORS in scr_config.gml
varying vec2 v_vTexcoord;
varying vec4 v_vColour;

uniform vec3 u_outline;
uniform vec3 u_base1;
uniform vec3 u_base2;
uniform vec3 u_base3;

const vec3 SRC_OUTLINE = vec3(255.0, 255.0, 255.0) / 255.0; // #ffffff
const vec3 SRC_BASE1   = vec3(155.0, 173.0, 183.0) / 255.0; // #9badb7
const vec3 SRC_BASE2   = vec3( 34.0,  32.0,  52.0) / 255.0; // #222034
const vec3 SRC_BASE3   = vec3(  0.0,   0.0,   0.0) / 255.0; // #000000
const float MATCH      = 0.02;

void main()
{
    vec4 tex = texture2D(gm_BaseTexture, v_vTexcoord);
    vec3 rgb = tex.rgb;

    if      (distance(rgb, SRC_OUTLINE) < MATCH) rgb = u_outline;
    else if (distance(rgb, SRC_BASE1)   < MATCH) rgb = u_base1;
    else if (distance(rgb, SRC_BASE2)   < MATCH) rgb = u_base2;
    else if (distance(rgb, SRC_BASE3)   < MATCH) rgb = u_base3;

    gl_FragColor = v_vColour * vec4(rgb, tex.a);
}
