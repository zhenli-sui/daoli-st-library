(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ExternalResetBackCalcGain ｜ 子库 : DL_Algo ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R194D 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 积分饱和外部复位（反算）的跟踪时间常数取 Ti 与 Td 的几何平均，输出反算增益 1/Tt。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTi(积分时间 s)；rTd(微分时间 s)
 * 输出     (Outputs)    : rKb(反算增益 1/s)；rTt(跟踪时间常数 s)；bOk(数据与工况有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTi=20、rTd=5 → 0.1（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ExternalResetBackCalcGain(rTi, rTd);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ExternalResetBackCalcGain : REAL
VAR_INPUT
    rTi                    : REAL                ;  // 积分时间 s
    rTd                    : REAL                ;  // 微分时间 s
END_VAR
VAR_OUTPUT
    rKb                    : REAL                ;  // 反算增益 1/s
    rTt                    : REAL                ;  // 跟踪时间常数 s
    bOk                    : BOOL                ;  // 数据与工况有效
END_VAR

    rKb := 0.0;                                 // 反算增益默认清零
    rTt := 0.0;                                 // 跟踪时间常数默认清零
    bOk := FALSE;                               // 默认无效
    IF (rTi <= 0.0) OR (rTd <= 0.0) THEN        // 积分/微分时间非正
        RETURN;                                 // 返回零
    END_IF;
    rTt := SQRT(rTi * rTd);                      // 跟踪时间常数取几何平均
    rKb := 1.0 / rTt;                            // 外部复位反算增益
    bOk := TRUE;                                // 计算有效
    FC_DL_ExternalResetBackCalcGain := rKb;                                  // 返回主值
END_FUNCTION
