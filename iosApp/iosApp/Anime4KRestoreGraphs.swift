// Auto-generated from native/reader-restore/models by compile_ios_metal.py.
import Foundation

enum Anime4KRestoreGraphs {
    struct Pass {
        let kernel: String
        let inputs: [Int]
        let target: Int
    }

    struct ModelGraph {
        let key: String
        let halo: Int
        let nodeCount: Int
        let passes: [Pass]
    }

    static let models: [Int: ModelGraph] = [
        0: ModelGraph(
            key: "restore_s",
            halo: 4,
            nodeCount: 5,
            passes: [
            Pass(kernel: "ak_restore_s_0", inputs: [0], target: 1),
            Pass(kernel: "ak_restore_s_1", inputs: [1], target: 2),
            Pass(kernel: "ak_restore_s_2", inputs: [2], target: 3),
            Pass(kernel: "ak_restore_s_3", inputs: [0, 3], target: 4)
            ]
        ),
        1: ModelGraph(
            key: "restore_m",
            halo: 7,
            nodeCount: 9,
            passes: [
            Pass(kernel: "ak_restore_m_0", inputs: [0], target: 1),
            Pass(kernel: "ak_restore_m_1", inputs: [1], target: 2),
            Pass(kernel: "ak_restore_m_2", inputs: [2], target: 3),
            Pass(kernel: "ak_restore_m_3", inputs: [3], target: 4),
            Pass(kernel: "ak_restore_m_4", inputs: [4], target: 5),
            Pass(kernel: "ak_restore_m_5", inputs: [5], target: 6),
            Pass(kernel: "ak_restore_m_6", inputs: [6], target: 7),
            Pass(kernel: "ak_restore_m_7", inputs: [0, 1, 2, 3, 4, 5, 6, 7], target: 8)
            ]
        ),
        2: ModelGraph(
            key: "restore_l",
            halo: 5,
            nodeCount: 10,
            passes: [
            Pass(kernel: "ak_restore_l_0", inputs: [0], target: 1),
            Pass(kernel: "ak_restore_l_1", inputs: [0], target: 2),
            Pass(kernel: "ak_restore_l_2", inputs: [1, 2], target: 3),
            Pass(kernel: "ak_restore_l_3", inputs: [1, 2], target: 4),
            Pass(kernel: "ak_restore_l_4", inputs: [3, 4], target: 5),
            Pass(kernel: "ak_restore_l_5", inputs: [3, 4], target: 6),
            Pass(kernel: "ak_restore_l_6", inputs: [5, 6], target: 7),
            Pass(kernel: "ak_restore_l_7", inputs: [5, 6], target: 8),
            Pass(kernel: "ak_restore_l_8", inputs: [0, 7, 8], target: 9)
            ]
        ),
        3: ModelGraph(
            key: "restore_vl",
            halo: 8,
            nodeCount: 18,
            passes: [
            Pass(kernel: "ak_restore_vl_0", inputs: [0], target: 1),
            Pass(kernel: "ak_restore_vl_1", inputs: [0], target: 2),
            Pass(kernel: "ak_restore_vl_2", inputs: [1, 2], target: 3),
            Pass(kernel: "ak_restore_vl_3", inputs: [1, 2], target: 4),
            Pass(kernel: "ak_restore_vl_4", inputs: [3, 4], target: 5),
            Pass(kernel: "ak_restore_vl_5", inputs: [3, 4], target: 6),
            Pass(kernel: "ak_restore_vl_6", inputs: [5, 6], target: 7),
            Pass(kernel: "ak_restore_vl_7", inputs: [5, 6], target: 8),
            Pass(kernel: "ak_restore_vl_8", inputs: [7, 8], target: 9),
            Pass(kernel: "ak_restore_vl_9", inputs: [7, 8], target: 10),
            Pass(kernel: "ak_restore_vl_10", inputs: [9, 10], target: 11),
            Pass(kernel: "ak_restore_vl_11", inputs: [9, 10], target: 12),
            Pass(kernel: "ak_restore_vl_12", inputs: [11, 12], target: 13),
            Pass(kernel: "ak_restore_vl_13", inputs: [11, 12], target: 14),
            Pass(kernel: "ak_restore_vl_14", inputs: [13, 14], target: 15),
            Pass(kernel: "ak_restore_vl_15", inputs: [13, 14], target: 16),
            Pass(kernel: "ak_restore_vl_16", inputs: [0, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16], target: 17)
            ]
        ),
        4: ModelGraph(
            key: "restore_ul",
            halo: 8,
            nodeCount: 26,
            passes: [
            Pass(kernel: "ak_restore_ul_0", inputs: [0], target: 1),
            Pass(kernel: "ak_restore_ul_1", inputs: [0], target: 2),
            Pass(kernel: "ak_restore_ul_2", inputs: [0], target: 3),
            Pass(kernel: "ak_restore_ul_3", inputs: [1, 2, 3], target: 4),
            Pass(kernel: "ak_restore_ul_4", inputs: [1, 2, 3], target: 5),
            Pass(kernel: "ak_restore_ul_5", inputs: [1, 2, 3], target: 6),
            Pass(kernel: "ak_restore_ul_6", inputs: [4, 5, 6], target: 7),
            Pass(kernel: "ak_restore_ul_7", inputs: [4, 5, 6], target: 8),
            Pass(kernel: "ak_restore_ul_8", inputs: [4, 5, 6], target: 9),
            Pass(kernel: "ak_restore_ul_9", inputs: [7, 8, 9], target: 10),
            Pass(kernel: "ak_restore_ul_10", inputs: [7, 8, 9], target: 11),
            Pass(kernel: "ak_restore_ul_11", inputs: [7, 8, 9], target: 12),
            Pass(kernel: "ak_restore_ul_12", inputs: [10, 11, 12], target: 13),
            Pass(kernel: "ak_restore_ul_13", inputs: [10, 11, 12], target: 14),
            Pass(kernel: "ak_restore_ul_14", inputs: [10, 11, 12], target: 15),
            Pass(kernel: "ak_restore_ul_15", inputs: [13, 14, 15], target: 16),
            Pass(kernel: "ak_restore_ul_16", inputs: [13, 14, 15], target: 17),
            Pass(kernel: "ak_restore_ul_17", inputs: [13, 14, 15], target: 18),
            Pass(kernel: "ak_restore_ul_18", inputs: [16, 17, 18], target: 19),
            Pass(kernel: "ak_restore_ul_19", inputs: [16, 17, 18], target: 20),
            Pass(kernel: "ak_restore_ul_20", inputs: [16, 17, 18], target: 21),
            Pass(kernel: "ak_restore_ul_21", inputs: [19, 20, 21], target: 22),
            Pass(kernel: "ak_restore_ul_22", inputs: [19, 20, 21], target: 23),
            Pass(kernel: "ak_restore_ul_23", inputs: [19, 20, 21], target: 24),
            Pass(kernel: "ak_restore_ul_24", inputs: [0, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24], target: 25)
            ]
        ),
        5: ModelGraph(
            key: "soft_s",
            halo: 4,
            nodeCount: 5,
            passes: [
            Pass(kernel: "ak_soft_s_0", inputs: [0], target: 1),
            Pass(kernel: "ak_soft_s_1", inputs: [1], target: 2),
            Pass(kernel: "ak_soft_s_2", inputs: [2], target: 3),
            Pass(kernel: "ak_soft_s_3", inputs: [0, 3], target: 4)
            ]
        ),
        6: ModelGraph(
            key: "soft_m",
            halo: 7,
            nodeCount: 9,
            passes: [
            Pass(kernel: "ak_soft_m_0", inputs: [0], target: 1),
            Pass(kernel: "ak_soft_m_1", inputs: [1], target: 2),
            Pass(kernel: "ak_soft_m_2", inputs: [2], target: 3),
            Pass(kernel: "ak_soft_m_3", inputs: [3], target: 4),
            Pass(kernel: "ak_soft_m_4", inputs: [4], target: 5),
            Pass(kernel: "ak_soft_m_5", inputs: [5], target: 6),
            Pass(kernel: "ak_soft_m_6", inputs: [6], target: 7),
            Pass(kernel: "ak_soft_m_7", inputs: [0, 1, 2, 3, 4, 5, 6, 7], target: 8)
            ]
        ),
        7: ModelGraph(
            key: "soft_l",
            halo: 5,
            nodeCount: 10,
            passes: [
            Pass(kernel: "ak_soft_l_0", inputs: [0], target: 1),
            Pass(kernel: "ak_soft_l_1", inputs: [0], target: 2),
            Pass(kernel: "ak_soft_l_2", inputs: [1, 2], target: 3),
            Pass(kernel: "ak_soft_l_3", inputs: [1, 2], target: 4),
            Pass(kernel: "ak_soft_l_4", inputs: [3, 4], target: 5),
            Pass(kernel: "ak_soft_l_5", inputs: [3, 4], target: 6),
            Pass(kernel: "ak_soft_l_6", inputs: [5, 6], target: 7),
            Pass(kernel: "ak_soft_l_7", inputs: [5, 6], target: 8),
            Pass(kernel: "ak_soft_l_8", inputs: [0, 7, 8], target: 9)
            ]
        ),
        8: ModelGraph(
            key: "soft_vl",
            halo: 8,
            nodeCount: 18,
            passes: [
            Pass(kernel: "ak_soft_vl_0", inputs: [0], target: 1),
            Pass(kernel: "ak_soft_vl_1", inputs: [0], target: 2),
            Pass(kernel: "ak_soft_vl_2", inputs: [1, 2], target: 3),
            Pass(kernel: "ak_soft_vl_3", inputs: [1, 2], target: 4),
            Pass(kernel: "ak_soft_vl_4", inputs: [3, 4], target: 5),
            Pass(kernel: "ak_soft_vl_5", inputs: [3, 4], target: 6),
            Pass(kernel: "ak_soft_vl_6", inputs: [5, 6], target: 7),
            Pass(kernel: "ak_soft_vl_7", inputs: [5, 6], target: 8),
            Pass(kernel: "ak_soft_vl_8", inputs: [7, 8], target: 9),
            Pass(kernel: "ak_soft_vl_9", inputs: [7, 8], target: 10),
            Pass(kernel: "ak_soft_vl_10", inputs: [9, 10], target: 11),
            Pass(kernel: "ak_soft_vl_11", inputs: [9, 10], target: 12),
            Pass(kernel: "ak_soft_vl_12", inputs: [11, 12], target: 13),
            Pass(kernel: "ak_soft_vl_13", inputs: [11, 12], target: 14),
            Pass(kernel: "ak_soft_vl_14", inputs: [13, 14], target: 15),
            Pass(kernel: "ak_soft_vl_15", inputs: [13, 14], target: 16),
            Pass(kernel: "ak_soft_vl_16", inputs: [0, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16], target: 17)
            ]
        ),
        9: ModelGraph(
            key: "soft_ul",
            halo: 8,
            nodeCount: 26,
            passes: [
            Pass(kernel: "ak_soft_ul_0", inputs: [0], target: 1),
            Pass(kernel: "ak_soft_ul_1", inputs: [0], target: 2),
            Pass(kernel: "ak_soft_ul_2", inputs: [0], target: 3),
            Pass(kernel: "ak_soft_ul_3", inputs: [1, 2, 3], target: 4),
            Pass(kernel: "ak_soft_ul_4", inputs: [1, 2, 3], target: 5),
            Pass(kernel: "ak_soft_ul_5", inputs: [1, 2, 3], target: 6),
            Pass(kernel: "ak_soft_ul_6", inputs: [4, 5, 6], target: 7),
            Pass(kernel: "ak_soft_ul_7", inputs: [4, 5, 6], target: 8),
            Pass(kernel: "ak_soft_ul_8", inputs: [4, 5, 6], target: 9),
            Pass(kernel: "ak_soft_ul_9", inputs: [7, 8, 9], target: 10),
            Pass(kernel: "ak_soft_ul_10", inputs: [7, 8, 9], target: 11),
            Pass(kernel: "ak_soft_ul_11", inputs: [7, 8, 9], target: 12),
            Pass(kernel: "ak_soft_ul_12", inputs: [10, 11, 12], target: 13),
            Pass(kernel: "ak_soft_ul_13", inputs: [10, 11, 12], target: 14),
            Pass(kernel: "ak_soft_ul_14", inputs: [10, 11, 12], target: 15),
            Pass(kernel: "ak_soft_ul_15", inputs: [13, 14, 15], target: 16),
            Pass(kernel: "ak_soft_ul_16", inputs: [13, 14, 15], target: 17),
            Pass(kernel: "ak_soft_ul_17", inputs: [13, 14, 15], target: 18),
            Pass(kernel: "ak_soft_ul_18", inputs: [16, 17, 18], target: 19),
            Pass(kernel: "ak_soft_ul_19", inputs: [16, 17, 18], target: 20),
            Pass(kernel: "ak_soft_ul_20", inputs: [16, 17, 18], target: 21),
            Pass(kernel: "ak_soft_ul_21", inputs: [19, 20, 21], target: 22),
            Pass(kernel: "ak_soft_ul_22", inputs: [19, 20, 21], target: 23),
            Pass(kernel: "ak_soft_ul_23", inputs: [19, 20, 21], target: 24),
            Pass(kernel: "ak_soft_ul_24", inputs: [0, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24], target: 25)
            ]
        )
    ]
}
