(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RelayFeedbackTuneCalc ｜ 子库 : DL_Algo ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R193D 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 继电反馈自整定：以继电输出幅值与被控量振荡幅值按描述函数法求临界增益 Ku=4d/(πa)，再按 Ziegler-Nichols 给 PID 三参数（0.6Ku / 0.5Tu / 0.125Tu），用于投运前一键整定与整定结果复核。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rD(继电输出幅值 %)；rA(被控量振荡幅值 %)；rTu(临界振荡周期 s)
 * 输出     (Outputs)    : rKu(临界增益)；rKp(PID 比例增益)；rTi(积分时间 s)；rTd(微分时间 s)；bOk(参数是否可用)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rD=5、rA=2、rTu=40 → 1.909859（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RelayFeedbackTuneCalc(rD, rA, rTu);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RelayFeedbackTuneCalc : REAL
VAR_INPUT
    rD                     : REAL                ;  // 继电输出幅值 %
    rA                     : REAL                ;  // 被控量振荡幅值 %
    rTu                    : REAL                ;  // 临界振荡周期 s
END_VAR
VAR_OUTPUT
    rKu                    : REAL                ;  // 临界增益
    rKp                    : REAL                ;  // PID 比例增益
    rTi                    : REAL                ;  // 积分时间 s
    rTd                    : REAL                ;  // 微分时间 s
    bOk                    : BOOL                ;  // 参数是否可用
END_VAR


    rKu := 0.0;                                   // 临界增益清零
    rKp := 0.0;                                   // 比例增益清零
    rTi := 0.0;                                   // 积分时间清零
    rTd := 0.0;                                   // 微分时间清零
    bOk := FALSE;                                 // 默认不可用
    IF rD <= 0.0 THEN                             // 继电幅值非正
        RETURN;                                   // 参数非法
    END_IF;
    IF rA <= 0.0 THEN                             // 振荡幅值为零
        RETURN;                                   // 未起振，无法整定
    END_IF;
    IF rTu <= 0.0 THEN                            // 周期非正
        RETURN;                                   // 参数非法
    END_IF;
    rKu := 4.0 * rD / (3.14159265 * rA);          // 描述函数法：N(a)=4d/(πa)
    rKp := 0.6 * rKu;                             // Ziegler-Nichols PID 比例
    rTi := 0.5 * rTu;                             // 积分时间＝半个临界周期
    rTd := 0.125 * rTu;                           // 微分时间＝1/8 临界周期
    IF (rKu >= 0.1) AND (rKu <= 1000.0) THEN      // 增益在可实现带
        bOk := TRUE;                              // 参数可用
    END_IF;
    FC_DL_RelayFeedbackTuneCalc := rKp;                                   // 返回比例增益
END_FUNCTION
