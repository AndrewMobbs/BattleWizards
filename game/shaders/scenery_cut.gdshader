shader_type spatial;
// A wall or roof of a building that is cut away, so that people inside can be
// seen. See Piece.set_cutaway.
render_mode cull_disabled;
#define CUT_AWAY
#include "cut_away.gdshaderinc"
#include "masonry.gdshaderinc"
