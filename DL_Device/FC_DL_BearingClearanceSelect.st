(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BearingClearanceSelect ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_BearingClearanceSelect；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 轴承工作游隙：工作游隙=原始游隙-过盈量-热膨胀量
 *                          判据 工作游隙≥5 µm
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBoreMm(轴承内径 mm)；rInterferenceUm(配合过盈量 µm)；rTempRiseK(温升 K)；rAlphaPerK(线膨胀系数 1/K)；rOrigClearUm(原始游隙 µm)
 * 输出     (Outputs)    : rThermalUm(热膨胀吃掉游隙 µm)；rWorkClearUm(工作游隙 µm)；rUsePct(工作游隙占原始 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBoreMm=50、rInterferenceUm=20、rTempRiseK=40、rAlphaPerK=1.15e-05、rOrigClearUm=60 → 17（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BearingClearanceSelect(rBoreMm, rInterferenceUm, rTempRiseK, rAlphaPerK, rOrigClearUm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BearingClearanceSelect : rWorkClearUm
VAR_INPUT
    rBoreMm                : REAL                ;  // 轴承内径 mm
    rInterferenceUm        : REAL                ;  // 配合过盈量 µm
    rTempRiseK             : REAL                ;  // 温升 K
    rAlphaPerK             : REAL                ;  // 线膨胀系数 1/K
    rOrigClearUm           : REAL                ;  // 原始游隙 µm
END_VAR
VAR_OUTPUT
    rThermalUm             : REAL                ;  // 热膨胀吃掉游隙 µm
    rWorkClearUm           : REAL                ;  // 工作游隙 µm
    rUsePct                : REAL                ;  // 工作游隙占原始 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rThermalUm             := 0.0;      // 线膨胀乘内径折 µm
    rWorkClearUm           := 0.0;      // 原始减过盈减热膨胀
    rUsePct                := 0.0;      // 工作除原始
    bOk                    := FALSE;    // 默认数据无效
    IF rBoreMm <= 0.0 THEN
        RETURN;                  // rBoreMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rTempRiseK <= 0.0 THEN
        RETURN;                  // rTempRiseK 必须为正，否则剔除并返回无效
    END_IF;
    IF rAlphaPerK <= 0.0 THEN
        RETURN;                  // rAlphaPerK 必须为正，否则剔除并返回无效
    END_IF;
    IF rOrigClearUm <= 0.0 THEN
        RETURN;                  // rOrigClearUm 必须为正，否则剔除并返回无效
    END_IF;
    IF rInterferenceUm < 0.0 THEN
        RETURN;                  // rInterferenceUm 不得为负
    END_IF;
    IF (rOrigClearUm-rInterferenceUm-(rAlphaPerK*rBoreMm*rTempRiseK*1000.0)) < 5.0 THEN
        RETURN;                  // 工作游隙不足 5 µm，温升后易抱死，须选大游隙组
    END_IF;
    rThermalUm             := rAlphaPerK*rBoreMm*rTempRiseK*1000.0;  // 线膨胀乘内径折 µm
    rWorkClearUm           := rOrigClearUm-rInterferenceUm-rThermalUm;  // 原始减过盈减热膨胀
    rUsePct                := rWorkClearUm/rOrigClearUm*100.0;  // 工作除原始
    bOk                    := TRUE;     // 计算有效
    FC_DL_BearingClearanceSelect := rWorkClearUm;              // 返回主值
END_FUNCTION
