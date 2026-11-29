Lights1 jers_rosa_sling_star_Sling_Star_lights = gdSPDefLights1(
	0xFF, 0x7F, 0x0,
	0xFF, 0xEF, 0x75, 0x28, 0x28, 0x28);

Lights1 jers_rosa_sling_star_Fast3D_Material_lights = gdSPDefLights1(
	0x7F, 0x1, 0x0,
	0xFF, 0x6, 0x0, 0x28, 0x28, 0x28);

Gfx jers_rosa_sling_star_slingstar_ia8_aligner[] = {gsSPEndDisplayList()};
u8 jers_rosa_sling_star_slingstar_ia8[] = {
	#include "actors/jers_rosa_sling_star/slingstar.ia8.inc.c"
};

Vtx jers_rosa_sling_star_Sling_Star_DL_mesh_layer_4_vtx_0[6] = {
	{{ {100, -100, 0}, 0, {-16, 2032}, {0, 0, 129, 255} }},
	{{ {0, 100, 0}, 0, {1008, -16}, {0, 0, 129, 255} }},
	{{ {100, 100, 0}, 0, {-16, -16}, {0, 0, 129, 255} }},
	{{ {0, -100, 0}, 0, {1008, 2032}, {0, 0, 129, 255} }},
	{{ {-100, 100, 0}, 0, {-16, -16}, {0, 0, 129, 255} }},
	{{ {-100, -100, 0}, 0, {-16, 2032}, {0, 0, 129, 255} }},
};

Gfx jers_rosa_sling_star_Sling_Star_DL_mesh_layer_4_tri_0[] = {
	gsSPVertex(jers_rosa_sling_star_Sling_Star_DL_mesh_layer_4_vtx_0 + 0, 6, 0),
	gsSP2Triangles(0, 1, 2, 0, 0, 3, 1, 0),
	gsSP2Triangles(3, 4, 1, 0, 3, 5, 4, 0),
	gsSPEndDisplayList(),
};

Vtx jers_rosa_sling_star_Sling_Star_DL_mesh_layer_5_vtx_0[3] = {
	{{ {0, 0, 60}, 0, {1008, 1008}, {0, 127, 0, 255} }},
	{{ {24, 0, 11}, 0, {1008, -16}, {0, 127, 0, 255} }},
	{{ {-24, 0, 11}, 0, {-16, -16}, {0, 127, 0, 255} }},
};

Gfx jers_rosa_sling_star_Sling_Star_DL_mesh_layer_5_tri_0[] = {
	gsSPVertex(jers_rosa_sling_star_Sling_Star_DL_mesh_layer_5_vtx_0 + 0, 3, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSPEndDisplayList(),
};


Gfx mat_jers_rosa_sling_star_Sling_Star[] = {
	gsSPGeometryMode(G_CULL_BACK, 0),
	gsSPSetLights1(jers_rosa_sling_star_Sling_Star_lights),
	gsDPPipeSync(),
	gsDPSetCombineLERP(1, 0, SHADE, 0, TEXEL0, 0, ENVIRONMENT, 0, 1, 0, SHADE, 0, TEXEL0, 0, ENVIRONMENT, 0),
	gsSPTexture(65535, 65535, 0, 0, 1),
	gsDPSetTextureImage(G_IM_FMT_IA, G_IM_SIZ_8b_LOAD_BLOCK, 1, jers_rosa_sling_star_slingstar_ia8),
	gsDPSetTile(G_IM_FMT_IA, G_IM_SIZ_8b_LOAD_BLOCK, 0, 0, 7, 0, G_TX_WRAP | G_TX_NOMIRROR, 0, 0, G_TX_WRAP | G_TX_NOMIRROR, 0, 0),
	gsDPLoadBlock(7, 0, 0, 1023, 512),
	gsDPSetTile(G_IM_FMT_IA, G_IM_SIZ_8b, 4, 0, 0, 0, G_TX_CLAMP | G_TX_NOMIRROR, 6, 0, G_TX_CLAMP | G_TX_NOMIRROR, 5, 0),
	gsDPSetTileSize(0, 0, 0, 124, 252),
	gsSPEndDisplayList(),
};

Gfx mat_revert_jers_rosa_sling_star_Sling_Star[] = {
	gsSPGeometryMode(0, G_CULL_BACK),
	gsDPPipeSync(),
	gsSPEndDisplayList(),
};

Gfx mat_jers_rosa_sling_star_Fast3D_Material[] = {
	gsSPGeometryMode(G_CULL_BACK, 0),
	gsSPSetLights1(jers_rosa_sling_star_Fast3D_Material_lights),
	gsDPPipeSync(),
	gsDPSetCombineLERP(0, 0, 0, SHADE, 0, 0, 0, PRIMITIVE, 0, 0, 0, SHADE, 0, 0, 0, PRIMITIVE),
	gsSPTexture(65535, 65535, 0, 0, 1),
	gsDPSetPrimColor(0, 0, 255, 255, 255, 128),
	gsSPEndDisplayList(),
};

Gfx mat_revert_jers_rosa_sling_star_Fast3D_Material[] = {
	gsSPGeometryMode(0, G_CULL_BACK),
	gsDPPipeSync(),
	gsSPEndDisplayList(),
};

Gfx jers_rosa_sling_star_Sling_Star_DL_mesh_layer_4[] = {
	gsSPDisplayList(mat_jers_rosa_sling_star_Sling_Star),
	gsSPDisplayList(jers_rosa_sling_star_Sling_Star_DL_mesh_layer_4_tri_0),
	gsSPDisplayList(mat_revert_jers_rosa_sling_star_Sling_Star),
	gsDPPipeSync(),
	gsSPSetGeometryMode(G_LIGHTING),
	gsSPClearGeometryMode(G_TEXTURE_GEN),
	gsDPSetCombineLERP(0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT, 0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT),
	gsSPTexture(65535, 65535, 0, 0, 0),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsDPSetAlphaCompare(G_AC_NONE),
	gsSPEndDisplayList(),
};

Gfx jers_rosa_sling_star_Sling_Star_DL_mesh_layer_5[] = {
	gsSPDisplayList(mat_jers_rosa_sling_star_Fast3D_Material),
	gsSPDisplayList(jers_rosa_sling_star_Sling_Star_DL_mesh_layer_5_tri_0),
	gsSPDisplayList(mat_revert_jers_rosa_sling_star_Fast3D_Material),
	gsDPPipeSync(),
	gsSPSetGeometryMode(G_LIGHTING),
	gsSPClearGeometryMode(G_TEXTURE_GEN),
	gsDPSetCombineLERP(0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT, 0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT),
	gsSPTexture(65535, 65535, 0, 0, 0),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsDPSetAlphaCompare(G_AC_NONE),
	gsSPEndDisplayList(),
};

