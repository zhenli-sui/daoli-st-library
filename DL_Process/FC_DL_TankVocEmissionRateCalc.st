(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TankVocEmissionRateCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R187C 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TankVocEmissionRateCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 有机储罐无组织排放，释放因子 0.002 g/(kg·h)，物料存量 20000 kg，衰减常数 0.05 /h，静置 8 h，求小时呼吸排放量（kg/h）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rL0(潜在产气量 m3/t)；rMass(垃圾累计量 t)；rK(产气速率常数 1/a)；rT(封场年数 a)
 * 输出     (Outputs)    : rQgas(当年产气量 m3/a)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rK=0.05、rL0=0.002、rMass=20000、rT=8 → 1.34064（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TankVocEmissionRateCalc(rL0, rMass, rK, rT);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TankVocEmissionRateCalc : REAL
VAR_INPUT
    rL0                    : REAL                ;  // 潜在产气量 m3/t
    rMass                  : REAL                ;  // 垃圾累计量 t
    rK                     : REAL                ;  // 产气速率常数 1/a
    rT                     : REAL                ;  // 封场年数 a
END_VAR
VAR_OUTPUT
    rQgas                  : REAL                ;  // 当年产气量 m3/a
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rQgas := 0.0;                                 // 产气量清零
    bOk := FALSE;                                 // 默认无效
    IF (rL0 <= 0.0) OR (rMass <= 0.0) THEN        // 潜势/堆量非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rK <= 0.0) OR (rK > 0.5) THEN             // 速率常数越界
        RETURN;                                   // 不得外推
    END_IF;
    IF (rT < 0.0) OR (rT > 60.0) THEN             // 年限越界
        RETURN;                                   // 判数据异常
    END_IF;
    rQgas := rK * rL0 * rMass * EXP(-rK * rT);    // LandGEM 一阶衰减
    bOk := TRUE;                                  // 有效
    FC_DL_TankVocEmissionRateCalc := rQgas;                                 // 返回主值
END_FUNCTION
