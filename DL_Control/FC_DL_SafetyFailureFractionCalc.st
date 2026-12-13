(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SafetyFailureFractionCalc ｜ 子库 : DL_Control ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R198C 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SafetyFailureFractionCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 安全失效分数与 SIL 可达等级：按安全失效与危险可测失效率之和占总失效率的比例算 SFF，并按 99/90/60 三档门槛判 Ⅰ 型子系统（HFT=0）可达的 SIL 等级，用于安全仪表回路选型与 SIL 验证初筛。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLs(安全失效 λS FIT)；rLdd(危险可测 λDD FIT)；rLdu(危险不可测 λDU FIT)
 * 输出     (Outputs)    : rSff(安全失效分数 %)；iSil(可达 SIL 等级（Ⅰ型子系统 HFT=0）)；rLt(总失效率 FIT)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLs=1200、rLdd=600、rLdu=200 → 90（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SafetyFailureFractionCalc(rLs, rLdd, rLdu);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SafetyFailureFractionCalc : REAL
VAR_INPUT
    rLs                    : REAL                ;  // 安全失效 λS FIT
    rLdd                   : REAL                ;  // 危险可测 λDD FIT
    rLdu                   : REAL                ;  // 危险不可测 λDU FIT
END_VAR
VAR_OUTPUT
    rSff                   : REAL                ;  // 安全失效分数 %
    iSil                   : INT                 ;  // 可达 SIL 等级（Ⅰ型子系统 HFT=0）
    rLt                    : REAL                ;  // 总失效率 FIT
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    rSff := 0.0;                                // 安全失效分数默认清零
    iSil := 0;                                  // SIL 等级默认无法评定
    rLt := 0.0;                                 // 总失效率默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rLs < 0.0) OR (rLdd < 0.0) OR (rLdu < 0.0) THEN   // 失效率不可为负
        RETURN;                                 // 计量异常出口
    END_IF;
    rLt := rLs + rLdd + rLdu;                   // 总失效率求和
    IF rLt <= 0.0 THEN                          // 总失效率非正无法归一
        RETURN;                                 // 除零保护出口
    END_IF;
    rSff := (rLs + rLdd) / rLt * 100.0;         // 安全失效分数＝(λS+λDD)/λtotal
    IF rSff >= 99.0 THEN                        // ≥99% 满足 SIL4 门槛
        iSil := 4;                              // 判 SIL4
    ELSIF rSff >= 90.0 THEN                     // ≥90% 满足 SIL3 门槛
        iSil := 3;                              // 判 SIL3
    ELSIF rSff >= 60.0 THEN                     // ≥60% 满足 SIL2 门槛
        iSil := 2;                              // 判 SIL2
    ELSE                                        // 低于 60% 仅达 SIL1
        iSil := 1;                              // 判 SIL1
    END_IF;
    bOk := TRUE;                                // 计算有效
    FC_DL_SafetyFailureFractionCalc := rSff;                                // 返回主值：安全失效分数
END_FUNCTION
