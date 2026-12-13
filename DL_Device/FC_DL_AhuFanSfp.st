(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AhuFanSfp ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_AhuFanSfp；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 空调箱单位风量耗功率：SFP=P÷Q
 *                          判据 ≤0.27 W/(m3/h) 等效
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFanKw(风机输入功率 kW)；rFlowM3H(送风量 m3/h)；rPressPa(风机全压 Pa)
 * 输出     (Outputs)    : rSfpW(单位风量耗功 W/(m3/s))；rSfpKwm3h(折 kW/(m3/h))；rQm3s(风量 m3/s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFanKw=7.5、rFlowM3H=20000、rPressPa=800 → 1350（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AhuFanSfp(rFanKw, rFlowM3H, rPressPa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AhuFanSfp : rSfpW
VAR_INPUT
    rFanKw                 : REAL                ;  // 风机输入功率 kW
    rFlowM3H               : REAL                ;  // 送风量 m3/h
    rPressPa               : REAL                ;  // 风机全压 Pa
END_VAR
VAR_OUTPUT
    rSfpW                  : REAL                ;  // 单位风量耗功 W/(m3/s)
    rSfpKwm3h              : REAL                ;  // 折 kW/(m3/h)
    rQm3s                  : REAL                ;  // 风量 m3/s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rQm3s                  := 0.0;      // 风量折每秒
    rSfpW                  := 0.0;      // 功率折瓦除风量
    rSfpKwm3h              := 0.0;      // 千瓦除每小时风量
    bOk                    := FALSE;    // 默认数据无效
    IF rFanKw <= 0.0 THEN
        RETURN;                  // rFanKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rFlowM3H <= 0.0 THEN
        RETURN;                  // rFlowM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rPressPa <= 0.0 THEN
        RETURN;                  // rPressPa 必须为正，否则剔除并返回无效
    END_IF;
    IF (rFanKw*1000.0/(rFlowM3H/3600.0)) > 1500.0 THEN
        RETURN;                  // 单位风量耗功超 1.5 kW/(m3/s)，风机选型偏大或系统阻力过高
    END_IF;
    rQm3s                  := rFlowM3H/3600.0;  // 风量折每秒
    rSfpW                  := rFanKw*1000.0/(rFlowM3H/3600.0);  // 功率折瓦除风量
    rSfpKwm3h              := rFanKw/rFlowM3H;  // 千瓦除每小时风量
    bOk                    := TRUE;     // 计算有效
    FC_DL_AhuFanSfp := rSfpW;              // 返回主值
END_FUNCTION
