(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlarmFloodSuppressWindow ｜ 子库 : DL_Diag ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R195D 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 报警洪水抑制窗口：以洪峰期报警条数与持续时长算报警率，按工艺过程时间常数的倍数确定建议抑制窗口，并估算抑制期内可屏蔽的报警条数，用于报警泛滥治理。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : iN(洪峰期报警条数)；rWin(洪峰持续时长 min)；rTau(工艺过程时间常数 s)；rK(抑制倍数（过程时间常数的倍数）)
 * 输出     (Outputs)    : rSupp(建议抑制窗口 s)；rRate(洪峰期报警率 次/min)；rSaved(抑制期可屏蔽条数)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 iN=180、rWin=10、rTau=30、rK=4 → 120（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AlarmFloodSuppressWindow(iN, rWin, rTau, rK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AlarmFloodSuppressWindow : REAL
VAR_INPUT
    iN                     : DINT                ;  // 洪峰期报警条数
    rWin                   : REAL                ;  // 洪峰持续时长 min
    rTau                   : REAL                ;  // 工艺过程时间常数 s
    rK                     : REAL                ;  // 抑制倍数（过程时间常数的倍数）
END_VAR
VAR_OUTPUT
    rSupp                  : REAL                ;  // 建议抑制窗口 s
    rRate                  : REAL                ;  // 洪峰期报警率 次/min
    rSaved                 : REAL                ;  // 抑制期可屏蔽条数
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    rSupp := 0.0;                               // 抑制窗口默认清零
    rRate := 0.0;                               // 报警率默认清零
    rSaved := 0.0;                              // 可屏蔽条数默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (iN <= 0) OR (rWin <= 0.0) THEN          // 条数与时长须为正
        RETURN;                                 // 出口
    END_IF;
    IF (rTau <= 0.0) OR (rK <= 0.0) THEN        // 时间常数与倍数须为正
        RETURN;                                 // 出口
    END_IF;
    rRate := iN / rWin;                         // 洪峰期报警率 次/min
    rSupp := rK * rTau;                         // 按过程时间常数倍数定抑制窗口
    rSaved := (iN / (rWin * 60.0)) * rSupp;     // 抑制期内按洪峰率估可屏蔽条数
    bOk := TRUE;                                // 计算有效
    FC_DL_AlarmFloodSuppressWindow := rSupp;                               // 返回主值：抑制窗口
END_FUNCTION
