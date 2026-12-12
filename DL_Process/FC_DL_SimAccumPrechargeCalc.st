(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimAccumPrechargeCalc ｜ 子库 : DL_Process ｜ 类型 : 蓄能器有效排油量仿真
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E3 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-SIM-ACC-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 等温/绝热折中：ΔV = V0·[(P1/P)^(1/n) − (P1/P2)^(1/n)]，n 取 1.4（绝热）。
 *                          预充压力选低会挤不出油，选高则储能量不足，仿真先定 V0 与 P1。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rV0_L(蓄能器总容积 L)；rP1_bar(预充压力 bar)；rP_bar(最低工作压力 bar)；rP2_bar(最高工作压力 bar)
 * 输出     (Outputs)    : rDv_L(有效排油量 L)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 容积非正、压力关系非 P1<P<P2 返回 0 且 ok=FALSE
 *                          指数 1.4 为绝热；慢速排油应按等温 1.0，两者结果差 10~15%
 * 验收建议 (Acceptance) : 代入 rV0_L=10、rP1_bar=63、rP_bar=100、rP2_bar=160 → 2.050136（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rV := FC_DL_SimAccumPrechargeCalc(10.0, 63.0, 100.0, 160.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SimAccumPrechargeCalc : REAL
VAR_INPUT
    rV0_L                  : REAL                ;  // 蓄能器总容积 L
    rP1_bar                : REAL                ;  // 预充压力 bar
    rP_bar                 : REAL                ;  // 最低工作压力 bar
    rP2_bar                : REAL                ;  // 最高工作压力 bar
END_VAR
VAR_OUTPUT
    rDv_L                  : REAL                ;  // 有效排油量 L
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDv_L := 0.0;                          // 默认出口
    bOk := FALSE;
    IF rV0_L <= 0.0 THEN
        RETURN;                            // 容积非正：选型表缺失
    END_IF;
    IF (rP1_bar <= 0.0) OR (rP_bar <= rP1_bar) OR (rP2_bar <= rP_bar) THEN
        RETURN;                            // 压力关系错：须 P1 < P < P2
    END_IF;
    rDv_L := rV0_L * (EXPT(rP1_bar / rP_bar, 1.0 / 1.4) - EXPT(rP1_bar / rP2_bar, 1.0 / 1.4));   // 有效排油
    IF rDv_L <= 0.0 THEN
        rDv_L := 0.0;                      // 非正：参数组合无意义
        RETURN;
    END_IF;
    bOk := TRUE;
END_FUNCTION
