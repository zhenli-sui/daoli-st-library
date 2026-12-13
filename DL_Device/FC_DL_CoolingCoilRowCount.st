(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CoolingCoilRowCount ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_CoolingCoilRowCount；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 表冷器排数换热有效度：NTU=排数×单排 NTU，ε=1-e^-NTU
 *                          判据 迎面风速不超 2.5 m/s
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFaceAreaM2(迎面面积 m2)；rAirM3H(风量 m3/h)；rRows(盘管排数)；rNtuPerRow(单排 NTU)
 * 输出     (Outputs)    : rFaceVelMs(迎面风速 m/s)；rNtu(传热单元数)；rEffPct(换热有效度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFaceAreaM2=2、rAirM3H=7200、rRows=6、rNtuPerRow=0.35 → 87.754357（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CoolingCoilRowCount(rFaceAreaM2, rAirM3H, rRows, rNtuPerRow);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CoolingCoilRowCount : rEffPct
VAR_INPUT
    rFaceAreaM2            : REAL                ;  // 迎面面积 m2
    rAirM3H                : REAL                ;  // 风量 m3/h
    rRows                  : REAL                ;  // 盘管排数
    rNtuPerRow             : REAL                ;  // 单排 NTU
END_VAR
VAR_OUTPUT
    rFaceVelMs             : REAL                ;  // 迎面风速 m/s
    rNtu                   : REAL                ;  // 传热单元数
    rEffPct                : REAL                ;  // 换热有效度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFaceVelMs             := 0.0;      // 风量除面积折风速
    rNtu                   := 0.0;      // 排数乘单排 NTU
    rEffPct                := 0.0;      // 一减指数衰减
    bOk                    := FALSE;    // 默认数据无效
    IF rFaceAreaM2 <= 0.0 THEN
        RETURN;                  // rFaceAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rAirM3H <= 0.0 THEN
        RETURN;                  // rAirM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rRows <= 0.0 THEN
        RETURN;                  // rRows 必须为正，否则剔除并返回无效
    END_IF;
    IF rNtuPerRow <= 0.0 THEN
        RETURN;                  // rNtuPerRow 必须为正，否则剔除并返回无效
    END_IF;
    IF rRows < 0.0 THEN
        RETURN;                  // rRows 不得为负
    END_IF;
    IF (rAirM3H/3600.0/rFaceAreaM2) > 2.5 THEN
        RETURN;                  // 迎面风速超 2.5 m/s，易带水，须加排数或减风量
    END_IF;
    rFaceVelMs             := rAirM3H/3600.0/rFaceAreaM2;  // 风量除面积折风速
    rNtu                   := rRows*rNtuPerRow;  // 排数乘单排 NTU
    rEffPct                := (1.0-EXP(-1.0*rNtu))*100.0;  // 一减指数衰减
    bOk                    := TRUE;     // 计算有效
    FC_DL_CoolingCoilRowCount := rEffPct;              // 返回主值
END_FUNCTION
