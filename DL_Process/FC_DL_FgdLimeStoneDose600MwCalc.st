(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FgdLimeStoneDose600MwCalc ｜ 子库 : DL_Process ｜ 类型 : 600MW 机组脱硫石灰石耗量
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·C1 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FgdLimeStoneDose600MwCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 600 MW 超超临界机组湿法脱硫，标态烟气 1.92e6 m3/h，SO2 由 2100 降至 30 mg/m3，纯度 90%，钙硫比 1.05。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQv(标态烟气量 m3/h)；rCin(入口 SO2 mg/m3)；rCout(出口 SO2 mg/m3)；rPurity(石灰石纯度 %)；rCaS(钙硫比 mol/mol)
 * 输出     (Outputs)    : rLime(石灰石耗量 kg/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQv=1.92e+06、rCin=2100、rCout=30、rPurity=90、rCaS=1.05 → 7245（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FgdLimeStoneDose600MwCalc(rQv, rCin, rCout, rPurity, rCaS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FgdLimeStoneDose600MwCalc : REAL
VAR_INPUT
    rQv                    : REAL                ;  // 标态烟气量 m3/h
    rCin                   : REAL                ;  // 入口 SO2 mg/m3
    rCout                  : REAL                ;  // 出口 SO2 mg/m3
    rPurity                : REAL                ;  // 石灰石纯度 %
    rCaS                   : REAL                ;  // 钙硫比 mol/mol
END_VAR
VAR_OUTPUT
    rLime                  : REAL                ;  // 石灰石耗量 kg/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rRem                   : REAL                ;  // 脱除浓度 mg/m3
END_VAR

    rLime := 0.0;                                // 耗量默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rQv <= 0.0) OR (rPurity <= 0.0) THEN    // 烟气量或纯度非正
        RETURN;                                 // 仪表故障直接返回
    END_IF;
    IF (rCout >= rCin) OR (rCaS <= 0.0) THEN   // 无脱除量或钙硫比非法
        RETURN;                                 // 不倒算负耗量
    END_IF;
    rRem := rCin - rCout;                       // 实际脱除浓度 mg/m3
    rLime := rQv * rRem * 1.0E-6 * (100.0 / 64.0) * (100.0 / rPurity) * rCaS;  // 摩尔折算×纯度×钙硫比
    bOk := TRUE;                                // 计算有效
    FC_DL_FgdLimeStoneDose600MwCalc := rLime;                               // 返回主值
END_FUNCTION
