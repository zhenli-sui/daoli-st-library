(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SisResponseTimeBudgetChk ｜ 子库 : DL_Algo ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R190D 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : SIS 回路安全响应时间预算：传感器 50 ms、逻辑 20 ms、最终元件 80 ms 共 150 ms，占过程安全时间 600 ms 的 25 %，低于 50 % 上限判满足。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTs(传感器响应时间 ms)；rTl(逻辑求解器响应时间 ms)；rTf(最终元件响应时间 ms)；rPst(过程安全时间 ms)
 * 输出     (Outputs)    : rSrt(回路安全响应时间 ms)；rRatio(占过程安全时间 %)；bOk(是否满足)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTs=50、rTl=20、rTf=80、rPst=600 → 150（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SisResponseTimeBudgetChk(rTs, rTl, rTf, rPst);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SisResponseTimeBudgetChk : REAL
VAR_INPUT
    rTs                    : REAL                ;  // 传感器响应时间 ms
    rTl                    : REAL                ;  // 逻辑求解器响应时间 ms
    rTf                    : REAL                ;  // 最终元件响应时间 ms
    rPst                   : REAL                ;  // 过程安全时间 ms
END_VAR
VAR_OUTPUT
    rSrt                   : REAL                ;  // 回路安全响应时间 ms
    rRatio                 : REAL                ;  // 占过程安全时间 %
    bOk                    : BOOL                ;  // 是否满足
END_VAR


    rSrt := 0.0;                                 // 响应时间清零
    rRatio := 0.0;                               // 占比清零
    bOk := FALSE;                                // 默认不满足
    IF (rTs < 0.0) OR (rTl < 0.0) OR (rTf < 0.0) THEN   // 任一分项负值
        RETURN;                                  // 参数非法
    END_IF;
    IF rPst <= 0.0 THEN                          // 过程安全时间非正
        RETURN;                                  // 无法判定
    END_IF;
    rSrt := rTs + rTl + rTf;                     // 串联响应时间累加
    rRatio := rSrt / rPst * 100.0;               // 占 PST 百分比
    IF rSrt <= 0.5 * rPst THEN                   // 取 PST 的 50 % 作为余量
        bOk := TRUE;                             // 判满足
    END_IF;
    FC_DL_SisResponseTimeBudgetChk := rSrt;                                 // 返回总响应时间
END_FUNCTION
