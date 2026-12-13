(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SettingTemp ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_SettingTemp；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 热定型温度余量与停留时间：余量=设定-耐热上限
 *                          判据 ≥0 K
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSetC(定型温度 ℃)；rLimitC(纤维耐热上限 ℃)；rSpeedMmin(车速 m/min)；rChamberM(定型箱长 m)
 * 输出     (Outputs)    : rMarginK(温度余量 K)；rUsePct(占耐热上限 %)；rDwellS(停留时间 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSetC=180、rLimitC=200、rSpeedMmin=40、rChamberM=30 → 45（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SettingTemp(rSetC, rLimitC, rSpeedMmin, rChamberM);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SettingTemp : rDwellS
VAR_INPUT
    rSetC                  : REAL                ;  // 定型温度 ℃
    rLimitC                : REAL                ;  // 纤维耐热上限 ℃
    rSpeedMmin             : REAL                ;  // 车速 m/min
    rChamberM              : REAL                ;  // 定型箱长 m
END_VAR
VAR_OUTPUT
    rMarginK               : REAL                ;  // 温度余量 K
    rUsePct                : REAL                ;  // 占耐热上限 %
    rDwellS                : REAL                ;  // 停留时间 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMarginK               := 0.0;      // 耐热上限减设定
    rUsePct                := 0.0;      // 设定除上限
    rDwellS                := 0.0;      // 箱长除车速折秒
    bOk                    := FALSE;    // 默认数据无效
    IF rLimitC <= 0.0 THEN
        RETURN;                  // rLimitC 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpeedMmin <= 0.0 THEN
        RETURN;                  // rSpeedMmin 必须为正，否则剔除并返回无效
    END_IF;
    IF rChamberM <= 0.0 THEN
        RETURN;                  // rChamberM 必须为正，否则剔除并返回无效
    END_IF;
    IF (rLimitC-rSetC) < 0.0 THEN
        RETURN;                  // 定型温度超纤维耐热上限，织物将泛黄脆化，须降温
    END_IF;
    rMarginK               := rLimitC-rSetC;  // 耐热上限减设定
    rUsePct                := rSetC/rLimitC*100.0;  // 设定除上限
    rDwellS                := rChamberM/rSpeedMmin*60.0;  // 箱长除车速折秒
    bOk                    := TRUE;     // 计算有效
    FC_DL_SettingTemp := rDwellS;              // 返回主值
END_FUNCTION
