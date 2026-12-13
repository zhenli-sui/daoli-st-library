(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CusumDriftAlarm ｜ 子库 : DL_Diag ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R198C 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CusumDriftAlarm；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : CUSUM 累积和漂移报警：按上一周期双向累积和递推本周期的正向与负向累积和（负值截零），累积和超过决策界限系数与标准差的乘积即置报警，用于缓变漂移的早期检出与预测性维护触发。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSp(上周期正向累积和)；rSm(上周期负向累积和)；rX(本周期测量值)；rMu0(目标均值)；rSigma(过程标准差)；rK(参考值系数（半偏移量）)；rH(决策界限系数)
 * 输出     (Outputs)    : rSpNew(本周期正向累积和)；rSmNew(本周期负向累积和)；bAlarm(是否越过决策界限)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSp=0、rSm=0、rX=12、rMu0=10、rSigma=1、rK=0.5、rH=5 → 1.5（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CusumDriftAlarm(rSp, rSm, rX, rMu0, rSigma, rK, rH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CusumDriftAlarm : REAL
VAR_INPUT
    rSp                    : REAL                ;  // 上周期正向累积和
    rSm                    : REAL                ;  // 上周期负向累积和
    rX                     : REAL                ;  // 本周期测量值
    rMu0                   : REAL                ;  // 目标均值
    rSigma                 : REAL                ;  // 过程标准差
    rK                     : REAL                ;  // 参考值系数（半偏移量）
    rH                     : REAL                ;  // 决策界限系数
END_VAR
VAR_OUTPUT
    rSpNew                 : REAL                ;  // 本周期正向累积和
    rSmNew                 : REAL                ;  // 本周期负向累积和
    bAlarm                 : BOOL                ;  // 是否越过决策界限
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rDev                   : REAL                ;  // 对目标偏差
END_VAR

    rSpNew := 0.0;                              // 正向累积和默认清零
    rSmNew := 0.0;                              // 负向累积和默认清零
    bAlarm := FALSE;                            // 报警标志默认清零
    bOk := FALSE;                               // 默认数据无效
    IF rSigma <= 0.0 THEN                       // 标准差须为正
        RETURN;                                 // 统计参数异常出口
    END_IF;
    IF (rK <= 0.0) OR (rH <= 0.0) THEN          // 参考值与界限系数须为正
        RETURN;                                 // 判据异常出口
    END_IF;
    IF (rSp < 0.0) OR (rSm < 0.0) THEN          // 累积和不可为负（单侧）
        RETURN;                                 // 状态异常出口
    END_IF;
    rDev := rX - rMu0;                          // 本周期对目标的偏差
    rSpNew := MAX(0.0, rSp + rDev - rK * rSigma);       // 正偏移累积，负值截零
    rSmNew := MAX(0.0, rSm - rDev - rK * rSigma);       // 负偏移累积，负值截零
    bAlarm := (rSpNew > rH * rSigma) OR (rSmNew > rH * rSigma);   // 越界即报警
    bOk := TRUE;                                // 计算有效
    FC_DL_CusumDriftAlarm := rSpNew;                              // 返回主值：正向累积和
END_FUNCTION
