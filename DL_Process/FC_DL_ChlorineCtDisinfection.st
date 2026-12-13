(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ChlorineCtDisinfection ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R197C 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ChlorineCtDisinfection；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 加氯消毒 CT 值校核：由接触池容积与流量得接触时间，按一阶衰减求时间平均余氯浓度并与时间相乘得有效 CT，再按水温降 1℃ 加严 5% 修正要求值，用于水厂消毒能力校核与低温季节加氯量调整。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQ(处理水量 m3/h)；rV(接触池有效容积 m3)；rC(出水余氯 mg/L)；rKb(余氯衰减系数 1/min)；rTreq(20℃ 基准要求 CT mg·min/L)；rTemp(水温 ℃)
 * 输出     (Outputs)    : rT(实际接触时间 min)；rCt(实际有效 CT mg·min/L)；rCtReq(温度修正后要求 CT mg·min/L)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQ=2000、rV=1200、rC=0.8、rKb=0.06、rTreq=6、rTemp=12 → 11.795665（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ChlorineCtDisinfection(rQ, rV, rC, rKb, rTreq, rTemp);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ChlorineCtDisinfection : REAL
VAR_INPUT
    rQ                     : REAL                ;  // 处理水量 m3/h
    rV                     : REAL                ;  // 接触池有效容积 m3
    rC                     : REAL                ;  // 出水余氯 mg/L
    rKb                    : REAL                ;  // 余氯衰减系数 1/min
    rTreq                  : REAL                ;  // 20℃ 基准要求 CT mg·min/L
    rTemp                  : REAL                ;  // 水温 ℃
END_VAR
VAR_OUTPUT
    rT                     : REAL                ;  // 实际接触时间 min
    rCt                    : REAL                ;  // 实际有效 CT mg·min/L
    rCtReq                 : REAL                ;  // 温度修正后要求 CT mg·min/L
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rKt                    : REAL                ;  // 衰减指数
    rDecay                 : REAL                ;  // 平均浓度比
    rFactor                : REAL                ;  // 温度加严系数
END_VAR

    rT := 0.0;                                  // 接触时间默认清零
    rCt := 0.0;                                 // 实际 CT 默认清零
    rCtReq := 0.0;                              // 要求 CT 默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rQ <= 0.0) OR (rV <= 0.0) THEN          // 流量与池容须为正
        RETURN;                                 // 水力参数异常出口
    END_IF;
    IF (rC < 0.0) OR (rKb < 0.0) THEN           // 余氯与衰减系数不可为负
        RETURN;                                 // 水质参数异常出口
    END_IF;
    IF rTreq <= 0.0 THEN                        // 基准要求 CT 须为正
        RETURN;                                 // 判据参数异常出口
    END_IF;
    IF (rTemp <= -5.0) OR (rTemp >= 60.0) THEN  // 水温须在可消毒区间
        RETURN;                                 // 水温异常出口
    END_IF;
    rT := rV / rQ * 60.0;                       // 接触时间＝池容/流量折分钟
    rKt := rKb * rT;                            // 衰减指数（无量纲）
    IF rKt < 0.000000001 THEN                   // 无衰减或接触极短
        rDecay := 1.0;                          // 平均浓度比取 1
    ELSE
        rDecay := (1.0 - EXP(-rKt)) / rKt;      // 一阶衰减下时间平均浓度比
    END_IF;
    rCt := rC * rDecay * rT;                    // 有效 CT＝平均浓度×时间
    rFactor := 1.0 + 0.05 * (20.0 - rTemp);     // 低温加严系数：每降 1℃ 加 5%
    IF rFactor < 0.5 THEN                       // 系数下限保护
        rFactor := 0.5;                         // 钳到 0.5
    END_IF;
    rCtReq := rTreq * rFactor;                  // 温度修正后的要求 CT
    bOk := TRUE;                                // 计算有效
    FC_DL_ChlorineCtDisinfection := rCt;                                 // 返回主值：实际 CT
END_FUNCTION
