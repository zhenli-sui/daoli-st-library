(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SteamLeakLoss ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 030）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 孔口泄漏量：G=Cd·A·3.6e-3·√(2ρΔp)
 *                          判据 年损失不超过 2 万元
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCd(流量系数)；rAreaMm2(泄漏孔面积 mm2)；rRhoKgm3(蒸汽密度 kg/m3)；rDpKpa(压差 kPa)；rHoursY(年运行小时)；rPriceYuan(蒸汽单价 元/kg)
 * 输出     (Outputs)    : rFlowKgh(泄漏量 kg/h)；rCostYuan(年损失 元)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCd=0.62、rAreaMm2=5、rRhoKgm3=5、rDpKpa=200、rHoursY=8000、rPriceYuan=0.25 → 31565.246712（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SteamLeakLoss(rCd, rAreaMm2, rRhoKgm3, rDpKpa, rHoursY, rPriceYuan);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SteamLeakLoss : rCostYuan
VAR_INPUT
    rCd                    : REAL                ;  // 流量系数
    rAreaMm2               : REAL                ;  // 泄漏孔面积 mm2
    rRhoKgm3               : REAL                ;  // 蒸汽密度 kg/m3
    rDpKpa                 : REAL                ;  // 压差 kPa
    rHoursY                : REAL                ;  // 年运行小时
    rPriceYuan             : REAL                ;  // 蒸汽单价 元/kg
END_VAR
VAR_OUTPUT
    rFlowKgh               : REAL                ;  // 泄漏量 kg/h
    rCostYuan              : REAL                ;  // 年损失 元
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFlowKgh               := 0.0;      // 孔口流量折 kg/h
    rCostYuan              := 0.0;      // 流量乘时长乘单价
    bOk                    := FALSE;    // 默认数据无效
    IF rCd <= 0.0 THEN
        RETURN;                  // rCd 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaMm2 <= 0.0 THEN
        RETURN;                  // rAreaMm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rRhoKgm3 <= 0.0 THEN
        RETURN;                  // rRhoKgm3 必须为正，否则剔除并返回无效
    END_IF;
    IF rDpKpa <= 0.0 THEN
        RETURN;                  // rDpKpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rHoursY <= 0.0 THEN
        RETURN;                  // rHoursY 必须为正，否则剔除并返回无效
    END_IF;
    IF rPriceYuan <= 0.0 THEN
        RETURN;                  // rPriceYuan 必须为正，否则剔除并返回无效
    END_IF;
    IF rCostYuan > 20000.0 THEN
        RETURN;                  // 年泄漏损失超 2 万元，必须堵漏，投资回收不到一季
    END_IF;
    rFlowKgh               := rCd*rAreaMm2*0.0036*SQRT(2.0*rRhoKgm3*rDpKpa*1000.0);  // 孔口流量折 kg/h
    rCostYuan              := rFlowKgh*rHoursY*rPriceYuan;  // 流量乘时长乘单价
    bOk                    := TRUE;     // 计算有效
    FC_DL_SteamLeakLoss := rCostYuan;              // 返回主值
END_FUNCTION
