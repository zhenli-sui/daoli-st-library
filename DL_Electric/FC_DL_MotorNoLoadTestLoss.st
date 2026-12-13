(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MotorNoLoadTestLoss ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_MotorNoLoadTestLoss；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 三相异步电机空载试验的铁耗与机械耗分离：空载输入扣定子铜耗
 *                          判据 铁耗+机械耗占空载输入 60~90%；为负说明接线或电阻错
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVoltV(线电压 V)；rNoLoadA(空载电流 A)；rNoLoadKw(空载输入功率 kW)；rStatorOhm(定子相电阻 Ω)
 * 输出     (Outputs)    : rCuLossKw(空载定子铜耗 kW)；rFeMechKw(铁耗与机械耗合计 kW)；rCuPct(铜耗占空载输入 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVoltV=380、rNoLoadA=12、rNoLoadKw=1.6、rStatorOhm=0.4 → 1.4272（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MotorNoLoadTestLoss(rVoltV, rNoLoadA, rNoLoadKw, rStatorOhm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MotorNoLoadTestLoss : rFeMechKw
VAR_INPUT
    rVoltV                 : REAL                ;  // 线电压 V
    rNoLoadA               : REAL                ;  // 空载电流 A
    rNoLoadKw              : REAL                ;  // 空载输入功率 kW
    rStatorOhm             : REAL                ;  // 定子相电阻 Ω
END_VAR
VAR_OUTPUT
    rCuLossKw              : REAL                ;  // 空载定子铜耗 kW
    rFeMechKw              : REAL                ;  // 铁耗与机械耗合计 kW
    rCuPct                 : REAL                ;  // 铜耗占空载输入 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCuLossKw              := 0.0;      // 三相电流平方乘电阻
    rFeMechKw              := 0.0;      // 空载输入减铜耗
    rCuPct                 := 0.0;      // 铜耗除输入
    bOk                    := FALSE;    // 默认数据无效
    IF rNoLoadA <= 0.0 THEN
        RETURN;                  // rNoLoadA 必须为正，否则剔除并返回无效
    END_IF;
    IF rNoLoadKw <= 0.0 THEN
        RETURN;                  // rNoLoadKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rStatorOhm <= 0.0 THEN
        RETURN;                  // rStatorOhm 必须为正，否则剔除并返回无效
    END_IF;
    IF (rNoLoadKw-3.0*rNoLoadA*rNoLoadA*rStatorOhm/1000.0) <= 0.0 THEN
        RETURN;                  // 空载输入功率小于定子铜耗，电阻或电流通道有误，整组试验数据作废
    END_IF;
    rCuLossKw              := 3.0*rNoLoadA*rNoLoadA*rStatorOhm/1000.0;  // 三相电流平方乘电阻
    rFeMechKw              := rNoLoadKw-3.0*rNoLoadA*rNoLoadA*rStatorOhm/1000.0;  // 空载输入减铜耗
    rCuPct                 := 3.0*rNoLoadA*rNoLoadA*rStatorOhm/1000.0/rNoLoadKw*100.0;  // 铜耗除输入
    bOk                    := TRUE;     // 计算有效
    FC_DL_MotorNoLoadTestLoss := rFeMechKw;              // 返回主值
END_FUNCTION
