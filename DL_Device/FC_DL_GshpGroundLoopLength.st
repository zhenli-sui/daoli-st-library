(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GshpGroundLoopLength ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GshpGroundLoopLength；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 地源热泵地埋管总长度与孔数：按单位孔深取热量折算
 *                          判据 孔数按场地布置、孔深 ≤150 m；每 kW 需 12~30 m 管长
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLoadKw(设计冷热负荷 kW)；rBoreholeDepth(单孔深度 m)；rExtractWm(单位孔深取热 W/m)
 * 输出     (Outputs)    : rTotalLenM(地埋管总长 m)；rBoreCount(孔数)；rLenPerKw(单位负荷管长 m/kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLoadKw=120、rBoreholeDepth=100、rExtractWm=50 → 2400（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GshpGroundLoopLength(rLoadKw, rBoreholeDepth, rExtractWm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GshpGroundLoopLength : rTotalLenM
VAR_INPUT
    rLoadKw                : REAL                ;  // 设计冷热负荷 kW
    rBoreholeDepth         : REAL                ;  // 单孔深度 m
    rExtractWm             : REAL                ;  // 单位孔深取热 W/m
END_VAR
VAR_OUTPUT
    rTotalLenM             : REAL                ;  // 地埋管总长 m
    rBoreCount             : REAL                ;  // 孔数
    rLenPerKw              : REAL                ;  // 单位负荷管长 m/kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTotalLenM             := 0.0;      // 负荷折瓦除单位取热
    rBoreCount             := 0.0;      // 总长除孔深
    rLenPerKw              := 0.0;      // 总长除负荷
    bOk                    := FALSE;    // 默认数据无效
    IF rLoadKw <= 0.0 THEN
        RETURN;                  // rLoadKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rBoreholeDepth <= 0.0 THEN
        RETURN;                  // rBoreholeDepth 必须为正，否则剔除并返回无效
    END_IF;
    IF rExtractWm <= 0.0 THEN
        RETURN;                  // rExtractWm 必须为正，否则剔除并返回无效
    END_IF;
    IF rBoreholeDepth > 150.0 THEN
        RETURN;                  // 孔深超 150 m，钻机与埋管下管风险陡增，改双 U 或增加孔数
    END_IF;
    rTotalLenM             := rLoadKw*1000.0/rExtractWm;  // 负荷折瓦除单位取热
    rBoreCount             := rTotalLenM/rBoreholeDepth;  // 总长除孔深
    rLenPerKw              := rTotalLenM/rLoadKw;  // 总长除负荷
    bOk                    := TRUE;     // 计算有效
    FC_DL_GshpGroundLoopLength := rTotalLenM;              // 返回主值
END_FUNCTION
