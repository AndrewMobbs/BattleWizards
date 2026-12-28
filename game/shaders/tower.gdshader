shader_type spatial;
// A tower that opens towards the camera, so that the stair inside can be seen.
render_mode cull_disabled;
#define OPENS
#include "cut_away.gdshaderinc"
#include "tower_cut.gdshaderinc"
#include "masonry.gdshaderinc"
