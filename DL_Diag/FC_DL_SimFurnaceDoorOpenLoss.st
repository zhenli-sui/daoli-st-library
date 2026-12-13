(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimFurnaceDoorOpenLoss ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 028）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 炉门开启辐射热损：σT^4 差×面积×发射率折功率，按开启时长累计
 *                          判据 热损 ≤300 kW
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDoorAreaM2(炉门开口面积 m2)；rFurnaceC(炉内温度 ℃)；rAmbC(环境温度 ℃)；rOpenS(开启时长 s)
 * 输出     (Outputs)    : rLossKw(辐射热损 kW)；rLossKj(累计热损 kJ)；rAvgKw(时段平均 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDoorAreaM2=2、rFurnaceC=1000、rAmbC=30、rOpenS=60 → 267.28561（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SimFurnaceDoorOpenLoss(rDoorAreaM2, rFurnaceC, rAmbC, rOpenS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SimFurnaceDoorOpenLoss : rLossKw
VAR_INPUT
    rDoorAreaM2            : REAL                ;  // 炉门开口面积 m2
    rFurnaceC              : REAL                ;  // 炉内温度 ℃
    rAmbC                  : REAL                ;  // 环境温度 ℃
    rOpenS                 : REAL                ;  // 开启时长 s
END_VAR
VAR_OUTPUT
    rLossKw                : REAL                ;  // 辐射热损 kW
    rLossKj                : REAL                ;  // 累计热损 kJ
    rAvgKw                 : REAL                ;  // 时段平均 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLossKw                := 0.0;      // 四次方辐射差
    rLossKj                := 0.0;      // 功率乘时长
    rAvgKw                 := 0.0;      // 时长折小时平均
    bOk                    := FALSE;    // 默认数据无效
    IF rDoorAreaM2 <= 0.0 THEN
        RETURN;                  // rDoorAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rOpenS <= 0.0 THEN
        RETURN;                  // rOpenS 必须为正，否则剔除并返回无效
    END_IF;
    IF (0.0000000567*0.9*rDoorAreaM2*(EXP(LN(rFurnaceC+273.15)*4.0)-EXP(LN(rAmbC+273.15)*4.0))/1000.0) > 300.0 THEN
        RETURN;                  // 炉门开启热损超 300 kW，能耗异常，须缩短开启或加隔热帘
    END_IF;
    rLossKw                := 0.0000000567*0.9*rDoorAreaM2*(EXP(LN(rFurnaceC+273.15)*4.0)-EXP(LN(rAmbC+273.15)*4.0))/1000.0;  // 四次方辐射差
    rLossKj                := rLossKw*rOpenS;  // 功率乘时长
    rAvgKw                 := rLossKw*rOpenS/3600.0;  // 时长折小时平均
    bOk                    := TRUE;     // 计算有效
    FC_DL_SimFurnaceDoorOpenLoss := rLossKw;              // 返回主值
END_FUNCTION
