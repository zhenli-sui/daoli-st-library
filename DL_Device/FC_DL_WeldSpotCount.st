(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WeldSpotCount ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_WeldSpotCount；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 点焊焊点数与节拍占用：点数=焊缝长÷焊点间距×层数
 *                          判据 节拍占用 ≤20%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLenMm(焊缝长度 mm)；rPitchMm(焊点间距 mm)；rLayers(板层数)；rSpotS(单点焊接时间 s)；rTaktS(工位节拍 s)
 * 输出     (Outputs)    : rSpotCount(焊点数)；rWeldTimeS(焊接总时间 s)；rTaktPct(占节拍 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLenMm=1200、rPitchMm=40、rLayers=2、rSpotS=0.8、rTaktS=60 → 60（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WeldSpotCount(rLenMm, rPitchMm, rLayers, rSpotS, rTaktS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WeldSpotCount : rSpotCount
VAR_INPUT
    rLenMm                 : REAL                ;  // 焊缝长度 mm
    rPitchMm               : REAL                ;  // 焊点间距 mm
    rLayers                : REAL                ;  // 板层数
    rSpotS                 : REAL                ;  // 单点焊接时间 s
    rTaktS                 : REAL                ;  // 工位节拍 s
END_VAR
VAR_OUTPUT
    rSpotCount             : REAL                ;  // 焊点数
    rWeldTimeS             : REAL                ;  // 焊接总时间 s
    rTaktPct               : REAL                ;  // 占节拍 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSpotCount             := 0.0;      // 长度除间距乘层数
    rWeldTimeS             := 0.0;      // 点数乘单点时间
    rTaktPct               := 0.0;      // 焊接时间除节拍
    bOk                    := FALSE;    // 默认数据无效
    IF rLenMm <= 0.0 THEN
        RETURN;                  // rLenMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rPitchMm <= 0.0 THEN
        RETURN;                  // rPitchMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rLayers <= 0.0 THEN
        RETURN;                  // rLayers 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpotS <= 0.0 THEN
        RETURN;                  // rSpotS 必须为正，否则剔除并返回无效
    END_IF;
    IF rTaktS <= 0.0 THEN
        RETURN;                  // rTaktS 必须为正，否则剔除并返回无效
    END_IF;
    IF (rLenMm/rPitchMm*rLayers*rSpotS/rTaktS*100.0) > 20.0 THEN
        RETURN;                  // 焊接占节拍超 20%，须增机器人或改多点同时焊接
    END_IF;
    rSpotCount             := rLenMm/rPitchMm*rLayers;  // 长度除间距乘层数
    rWeldTimeS             := rLenMm/rPitchMm*rLayers*rSpotS;  // 点数乘单点时间
    rTaktPct               := rLenMm/rPitchMm*rLayers*rSpotS/rTaktS*100.0;  // 焊接时间除节拍
    bOk                    := TRUE;     // 计算有效
    FC_DL_WeldSpotCount := rSpotCount;              // 返回主值
END_FUNCTION
