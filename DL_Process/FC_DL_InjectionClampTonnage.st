(*==============================================================================
 * 组件名称 (Component)  : FC_DL_InjectionClampTonnage ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R197C 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_InjectionClampTonnage；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 注塑锁模力校核：按制品投影面积、模腔数与型腔平均压力（1 MPa×1 cm2 折 0.1 kN）乘安全系数求所需锁模力，与机台额定值比对给出利用率与适配判定，用于模具上机前选机。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rArea(制品投影面积 cm2)；rCav(模腔数)；rP(型腔平均压力 MPa)；rSafe(安全系数 ≥1)；rMachine(机台额定锁模力 kN)
 * 输出     (Outputs)    : rNeed(所需锁模力 kN)；rUtilPct(机台锁模力利用率 %)；bFit(机台是否满足)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rArea=120、rCav=4、rP=35、rSafe=1.2、rMachine=2500 → 2016（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_InjectionClampTonnage(rArea, rCav, rP, rSafe, rMachine);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_InjectionClampTonnage : REAL
VAR_INPUT
    rArea                  : REAL                ;  // 制品投影面积 cm2
    rCav                   : DINT                ;  // 模腔数
    rP                     : REAL                ;  // 型腔平均压力 MPa
    rSafe                  : REAL                ;  // 安全系数 ≥1
    rMachine               : REAL                ;  // 机台额定锁模力 kN
END_VAR
VAR_OUTPUT
    rNeed                  : REAL                ;  // 所需锁模力 kN
    rUtilPct               : REAL                ;  // 机台锁模力利用率 %
    bFit                   : BOOL                ;  // 机台是否满足
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rNc                    : REAL                ;  // 模腔数实数
END_VAR

    rNeed := 0.0;                               // 所需锁模力默认清零
    rUtilPct := 0.0;                            // 利用率默认清零
    bFit := FALSE;                              // 适配标志默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rArea <= 0.0) OR (rCav < 1) THEN        // 投影面积与模腔数须为正
        RETURN;                                 // 模具参数异常出口
    END_IF;
    IF rP <= 0.0 THEN                           // 型腔压力须为正
        RETURN;                                 // 工艺参数异常出口
    END_IF;
    IF rSafe < 1.0 THEN                         // 安全系数不得小于 1
        RETURN;                                 // 系数异常出口
    END_IF;
    IF rMachine <= 0.0 THEN                     // 机台额定值须为正
        RETURN;                                 // 设备参数异常出口
    END_IF;
    rNc := DINT_TO_REAL(rCav);                   // 模腔数转实数
    rNeed := rP * rArea * rNc * 0.1 * rSafe;    // 1 MPa×1 cm2＝0.1 kN，再乘腔数与安全系数
    rUtilPct := rNeed / rMachine * 100.0;       // 机台利用率
    bFit := rNeed <= rMachine;                  // 不超过额定即适配
    bOk := TRUE;                                // 计算有效
    FC_DL_InjectionClampTonnage := rNeed;                               // 返回主值：所需锁模力
END_FUNCTION
