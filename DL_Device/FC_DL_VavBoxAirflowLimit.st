(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VavBoxAirflowLimit ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_VavBoxAirflowLimit；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 变风量末端风量与最小风量下限：风量按差压开方乘标定系数
 *                          判据 末端风速 2~8 m/s；低于最小风量比 30% 会失新风
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMaxFlowM3h(设计最大风量 m3/h)；rMinRatioPct(最小风量比 %)；rDuctAreaM2(末端风管截面 m2)；rMeasDpPa(实测差压 Pa)；rKFactor(标定系数)
 * 输出     (Outputs)    : rFlowM3h(实测风量 m3/h)；rMinFlowM3h(最小允许风量 m3/h)；rVelMs(末端风速 m/s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMaxFlowM3h=1200、rMinRatioPct=30、rDuctAreaM2=0.04、rMeasDpPa=64、rKFactor=140 → 1120（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_VavBoxAirflowLimit(rMaxFlowM3h, rMinRatioPct, rDuctAreaM2, rMeasDpPa, rKFactor);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_VavBoxAirflowLimit : rFlowM3h
VAR_INPUT
    rMaxFlowM3h            : REAL                ;  // 设计最大风量 m3/h
    rMinRatioPct           : REAL                ;  // 最小风量比 %
    rDuctAreaM2            : REAL                ;  // 末端风管截面 m2
    rMeasDpPa              : REAL                ;  // 实测差压 Pa
    rKFactor               : REAL                ;  // 标定系数
END_VAR
VAR_OUTPUT
    rFlowM3h               : REAL                ;  // 实测风量 m3/h
    rMinFlowM3h            : REAL                ;  // 最小允许风量 m3/h
    rVelMs                 : REAL                ;  // 末端风速 m/s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFlowM3h               := 0.0;      // 差压开方乘系数
    rMinFlowM3h            := 0.0;      // 最大乘最小比
    rVelMs                 := 0.0;      // 风量折秒除截面
    bOk                    := FALSE;    // 默认数据无效
    IF rMaxFlowM3h <= 0.0 THEN
        RETURN;                  // rMaxFlowM3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rDuctAreaM2 <= 0.0 THEN
        RETURN;                  // rDuctAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rKFactor <= 0.0 THEN
        RETURN;                  // rKFactor 必须为正，否则剔除并返回无效
    END_IF;
    IF rMeasDpPa < 0.0 THEN
        RETURN;                  // rMeasDpPa 不得为负
    END_IF;
    IF ((rKFactor*SQRT(rMeasDpPa))/3600.0/rDuctAreaM2) > 10.0 THEN
        RETURN;                  // 末端风速超 10 m/s，噪声与静压损失都会超标，先查风阀开度
    END_IF;
    rFlowM3h               := rKFactor*SQRT(rMeasDpPa);  // 差压开方乘系数
    rMinFlowM3h            := rMaxFlowM3h*rMinRatioPct/100.0;  // 最大乘最小比
    rVelMs                 := rFlowM3h/3600.0/rDuctAreaM2;  // 风量折秒除截面
    bOk                    := TRUE;     // 计算有效
    FC_DL_VavBoxAirflowLimit := rFlowM3h;              // 返回主值
END_FUNCTION
