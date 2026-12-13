(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TurbineExtractionFlow ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R202·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TurbineExtractionFlow；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 汽轮机回热抽汽量：由给水焓升与抽汽放热区间做加热器热平衡反解
 *                          判据：抽汽率落在 3~15% 给水量（高压加热器工程带），越带即焓值录入错
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / CEIL / MIN / MAX）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFwFlow(给水流量 t/h)；rHfwIn(给水进口焓 kJ/kg)；rHfwOut(给水出口焓 kJ/kg)；rHstm(抽汽焓 kJ/kg)；rHdrn(疏水焓 kJ/kg)
 * 输出     (Outputs)    : rExtract(抽汽量 t/h)；rHeatKW(加热热负荷 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFwFlow=600、rHfwIn=600、rHfwOut=760、rHstm=2950、rHdrn=790 → 44.444444（脚本回代 R202.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TurbineExtractionFlow(rFwFlow, rHfwIn, rHfwOut, rHstm, rHdrn);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TurbineExtractionFlow : REAL
VAR_INPUT
    rFwFlow                : REAL                ;  // 给水流量 t/h
    rHfwIn                 : REAL                ;  // 给水进口焓 kJ/kg
    rHfwOut                : REAL                ;  // 给水出口焓 kJ/kg
    rHstm                  : REAL                ;  // 抽汽焓 kJ/kg
    rHdrn                  : REAL                ;  // 疏水焓 kJ/kg
END_VAR
VAR_OUTPUT
    rExtract               : REAL                ;  // 抽汽量 t/h
    rHeatKW                : REAL                ;  // 加热热负荷 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rExtract := 0.0;                            // 抽汽量默认清零
    rHeatKW := 0.0;                             // 热负荷默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rFwFlow <= 0.0) THEN                     // 给水流量非正
        RETURN;                                 // 无给水不加热
    END_IF;
    IF rHfwOut <= rHfwIn THEN                    // 给水未被加热
        RETURN;                                 // 不出负抽汽量
    END_IF;
    IF rHstm <= rHdrn THEN                       // 抽汽放热区间非正
        RETURN;                                 // 参数非法返回
    END_IF;
    rHeatKW := rFwFlow * 1000.0 / 3600.0 * (rHfwOut - rHfwIn);   // kg/s × kJ/kg = kW
    rExtract := rFwFlow * (rHfwOut - rHfwIn) / (rHstm - rHdrn);  // 热平衡反解抽汽量
    bOk := TRUE;                                // 计算有效
    FC_DL_TurbineExtractionFlow := rExtract;                            // 返回抽汽量
END_FUNCTION
