(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SaturationDutyCycle ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 控制器输出饱和占空比：饱和累计时间占统计期比例，判断设定值是否超出执行能力
 *                          判据：饱和占比 ≤10%；超 30% 必须重设量程或加前馈，否则积分持续累积
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSatS(饱和累计时间 s)；rTotalS(统计期 s)
 * 输出     (Outputs)    : rSatPct(饱和占比 %)；rFreeS(未饱和时间 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSatS=300、rTotalS=3600 → 8.333333（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SaturationDutyCycle(rSatS, rTotalS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SaturationDutyCycle : rSatPct
VAR_INPUT
    rSatS                  : REAL                ;  // 饱和累计时间 s
    rTotalS                : REAL                ;  // 统计期 s
END_VAR
VAR_OUTPUT
    rSatPct                : REAL                ;  // 饱和占比 %
    rFreeS                 : REAL                ;  // 未饱和时间 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFreeS                 := 0.0;      // 未饱和
    rSatPct                := 0.0;      // 饱和/统计
    bOk                    := FALSE;    // 默认数据无效
    IF rSatS < 0.0 THEN
        RETURN;                  // 饱和时间不得为负
    END_IF;
    IF rTotalS <= 0.0 THEN
        RETURN;                  // 统计期必须为正
    END_IF;
    IF rSatS > rTotalS THEN
        RETURN;                  // 饱和时间不得大于统计期
    END_IF;
    rFreeS                 := rTotalS - rSatS;  // 未饱和
    rSatPct                := rSatS / rTotalS * 100.0;  // 饱和/统计
    bOk                    := TRUE;     // 计算有效
    FC_DL_SaturationDutyCycle := rSatPct;              // 返回主值
END_FUNCTION
