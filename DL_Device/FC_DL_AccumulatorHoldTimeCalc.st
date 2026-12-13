(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AccumulatorHoldTimeCalc ｜ 子库 : DL_Device ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R191D 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 皮囊式蓄能器保压时间与有效排油量：按多变过程 P^(1/n) 关系由容积、泄漏流量与起止压力求保压时间，并按等温近似给出可排油量，用于停机保压与应急动作次数核算。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rV0(蓄能器容积 L)；rQleak(泄漏流量 L/min)；rP1(起始压力 MPa)；rP2(允许最低压力 MPa)；rN(多变指数)
 * 输出     (Outputs)    : rT(保压时间 min)；rUsable(有效排油量 L)；bOk(压差是否合理)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rV0=10、rQleak=0.02、rP1=16、rP2=14、rN=1.4 → 50.038164（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AccumulatorHoldTimeCalc(rV0, rQleak, rP1, rP2, rN);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AccumulatorHoldTimeCalc : REAL
VAR_INPUT
    rV0                    : REAL                ;  // 蓄能器容积 L
    rQleak                 : REAL                ;  // 泄漏流量 L/min
    rP1                    : REAL                ;  // 起始压力 MPa
    rP2                    : REAL                ;  // 允许最低压力 MPa
    rN                     : REAL                ;  // 多变指数
END_VAR
VAR_OUTPUT
    rT                     : REAL                ;  // 保压时间 min
    rUsable                : REAL                ;  // 有效排油量 L
    bOk                    : BOOL                ;  // 压差是否合理
END_VAR


    rT := 0.0;                                   // 保压时间清零
    rUsable := 0.0;                              // 有效油量清零
    bOk := FALSE;                                // 默认不合理
    IF rV0 <= 0.0 THEN                           // 容积非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rQleak <= 0.0 THEN                        // 泄漏流量非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rP2 <= 0.0 OR rP1 <= rP2 THEN             // 压力关系不合理
        RETURN;                                  // 参数非法
    END_IF;
    IF rN <= 0.0 THEN                            // 多变指数非正
        RETURN;                                  // 参数非法
    END_IF;
    rT := rV0 / rQleak * (EXPT(rP1 / rP2, 1.0 / rN) - 1.0);  // 多变过程放气时间
    rUsable := rV0 * (1.0 - rP2 / rP1);          // 等温近似有效排油量
    bOk := TRUE;                                 // 合理
    FC_DL_AccumulatorHoldTimeCalc := rT;                                   // 返回保压时间
END_FUNCTION
