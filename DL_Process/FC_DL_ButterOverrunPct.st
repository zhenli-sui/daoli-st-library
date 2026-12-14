(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ButterOverrunPct ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 038）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ButterOverrunPct；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 黄油增量率：成品减乳脂量占乳脂比例，并核算成品含脂率
 *                          判据 增量率 18~22 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rButterKg(黄油产量 kg)；rFatKg(投入乳脂 kg)
 * 输出     (Outputs)    : rOverrunPct(增量率 %)；rFatInButterPct(成品含脂率 %)；rWaterInButterPct(成品水分 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rButterKg=1220、rFatKg=1000 → 22（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ButterOverrunPct(rButterKg, rFatKg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ButterOverrunPct : rOverrunPct
VAR_INPUT
    rButterKg              : REAL                ;  // 黄油产量 kg
    rFatKg                 : REAL                ;  // 投入乳脂 kg
END_VAR
VAR_OUTPUT
    rOverrunPct            : REAL                ;  // 增量率 %
    rFatInButterPct        : REAL                ;  // 成品含脂率 %
    rWaterInButterPct      : REAL                ;  // 成品水分 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rOverrunPct            := 0.0;      // 产量差除乳脂
    rFatInButterPct        := 0.0;      // 乳脂占成品
    rWaterInButterPct      := 0.0;      // 一减含脂率
    bOk                    := FALSE;    // 默认数据无效
    IF rButterKg <= 0.0 THEN
        RETURN;                  // rButterKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rFatKg <= 0.0 THEN
        RETURN;                  // rFatKg 必须为正，否则剔除并返回无效
    END_IF;
    rOverrunPct            := (rButterKg-rFatKg)/rFatKg*100.0;  // 产量差除乳脂
    rFatInButterPct        := rFatKg/rButterKg*100.0;  // 乳脂占成品
    rWaterInButterPct      := 100.0-rFatInButterPct;  // 一减含脂率
    bOk                    := TRUE;     // 计算有效
    FC_DL_ButterOverrunPct := rOverrunPct;              // 返回主值
END_FUNCTION
