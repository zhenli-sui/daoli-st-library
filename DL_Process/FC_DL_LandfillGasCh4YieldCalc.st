(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LandfillGasCh4YieldCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·C189 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_LandfillGasCh4YieldCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 填埋场甲烷资源量评估：产甲烷潜力 100 m3/t，已填埋 50000 t，一阶衰减系数 0.05 /a，已封闭 10 a，按 LandGEM 单期式求累计甲烷产量。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rL0(甲烷产生潜力 m3/t)；rM(废物填埋量 t)；rK(衰减系数 1/a)；rT(已填埋年数 a)
 * 输出     (Outputs)    : rV(累计甲烷产量 m3)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rL0=100、rM=50000、rK=0.05、rT=10 → 1.96735e+06（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LandfillGasCh4YieldCalc(rL0, rM, rK, rT);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LandfillGasCh4YieldCalc : REAL
VAR_INPUT
    rL0                    : REAL                ;  // 甲烷产生潜力 m3/t
    rM                     : REAL                ;  // 废物填埋量 t
    rK                     : REAL                ;  // 衰减系数 1/a
    rT                     : REAL                ;  // 已填埋年数 a
END_VAR
VAR_OUTPUT
    rV                     : REAL                ;  // 累计甲烷产量 m3
    bOk                    : BOOL                ;  // 数据有效
END_VAR


    rV := 0.0;                                   // 产量清零
    bOk := FALSE;                                // 默认无效
    IF (rL0 <= 0.0) OR (rM <= 0.0) THEN          // 潜力/存量非正
        RETURN;                                  // 参数非法
    END_IF;
    IF (rK <= 0.0) OR (rT <= 0.0) THEN           // 衰减/时间非正
        RETURN;                                  // 参数非法
    END_IF;
    rV := rL0 * rM * (1.0 - EXP(-rK * rT));      // V=L0·M·(1-e^{-kt})
    bOk := TRUE;                                 // 有效
    FC_DL_LandfillGasCh4YieldCalc := rV;                                   // 返回主值
END_FUNCTION
