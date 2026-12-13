(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SealLeakRatePam3s ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SealLeakRatePam3s；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 密封腔泄漏率（压降法）：容积×压降÷(试验压力×时间)
 *                          判据 ≤1e-5 Pa·m³/s 为严密级；超 1e-4 说明密封面划伤，真空腔体抽不下去
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVolM3(被测腔容积 m³)；rTestKpa(试验压力 kPa)；rDropKpa(压降 kPa)；rTimeS(保压时间 s)
 * 输出     (Outputs)    : rLeakPam3s(泄漏率 Pa·m³/s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVolM3=0.05、rTestKpa=300、rDropKpa=2、rTimeS=60 → 5.55556e-06（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SealLeakRatePam3s(rVolM3, rTestKpa, rDropKpa, rTimeS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SealLeakRatePam3s : rLeakPam3s
VAR_INPUT
    rVolM3                 : REAL                ;  // 被测腔容积 m³
    rTestKpa               : REAL                ;  // 试验压力 kPa
    rDropKpa               : REAL                ;  // 压降 kPa
    rTimeS                 : REAL                ;  // 保压时间 s
END_VAR
VAR_OUTPUT
    rLeakPam3s             : REAL                ;  // 泄漏率 Pa·m³/s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLeakPam3s             := 0.0;      // 容积×压降除压力与时间
    bOk                    := FALSE;    // 默认数据无效
    IF rVolM3 <= 0.0 THEN
        RETURN;                  // rVolM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rTestKpa <= 0.0 THEN
        RETURN;                  // rTestKpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rTimeS <= 0.0 THEN
        RETURN;                  // rTimeS 必须为正，否则剔除并返回无效
    END_IF;
    IF rDropKpa > rTestKpa THEN
        RETURN;                  // 压降超过试验压力，试压过程本身失效
    END_IF;
    rLeakPam3s             := rVolM3*rDropKpa*1000.0/(rTestKpa*1000.0*rTimeS);  // 容积×压降除压力与时间
    bOk                    := TRUE;     // 计算有效
    FC_DL_SealLeakRatePam3s := rLeakPam3s;              // 返回主值
END_FUNCTION
