#include "src/game/envfx_snow.h"

const GeoLayout jers_rosa_sling_star_piece_geo[] = {
	GEO_NODE_START(),
	GEO_OPEN_NODE(),
		GEO_SHADOW(1, 178, 75),
		GEO_OPEN_NODE(),
			GEO_ASM(0, jers_rosa_starbit_coin_rotation),
			GEO_ROTATION_NODE(LAYER_OPAQUE, 0, 0, 0),
			GEO_OPEN_NODE(),
				GEO_ANIMATED_PART(LAYER_OPAQUE, 0, 0, 0, jers_rosa_sling_star_piece_Star_Piece_DL_mesh_layer_1),
			GEO_CLOSE_NODE(),
		GEO_CLOSE_NODE(),
	GEO_CLOSE_NODE(),
	GEO_END(),
};
