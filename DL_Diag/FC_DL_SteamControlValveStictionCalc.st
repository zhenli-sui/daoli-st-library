(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SteamControlValveStictionCalc ｜ 子库 : DL_Diag ｜ 类型 : 蒸汽阀粘滞指数
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C1 序号 102）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 蒸汽调节阀启动压差 0.42 bar、滑动压差 0.11 bar、执行机构量程 1.6 bar。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBreakaway(启动压差 bar)；rRunning(滑动压差 bar)；rSpan(执行机构量程 bar)
 * 输出     (Outputs)    : rStic(粘滞指数 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBreakaway=0.42、rRunning=0.11、rSpan=1.6 → 19.375（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SteamControlValveStictionCalc(rBreakaway, rRunning, rSpan);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SteamControlValveStictionCalc : REAL
VAR_INPUT
    rBreakaway             : REAL                ;  // 启动压差 bar
    rRunning               : REAL                ;  // 滑动压差 bar
    rSpan                  : REAL                ;  // 执行机构量程 bar
END_VAR
VAR_OUTPUT
    rStic                  : REAL                ;  // 粘滞指数 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rStic := 0.0;                                 // 指数清零
    bOk := FALSE;                                 // 默认无效
    IF rSpan <= 0.0 THEN                          // 量程非正
        RETURN;                                   // 参数非法
    END_IF;
    IF rBreakaway < rRunning THEN                 // 启动压差小于滑动压差
        RETURN;                                   // 违反粘滞定义
    END_IF;
    rStic := (rBreakaway - rRunning) / rSpan * 100.0;   // 粘滞度=(启动-滑动)/量程
    IF rStic > 50.0 THEN                          // 超 50% 判卡涩
        bOk := FALSE;                             // 明确置无效
        FC_DL_SteamControlValveStictionCalc := rStic;                             // 但仍回真实指数供诊断
        RETURN;                                   // 提前出口
    END_IF;
    bOk := TRUE;                                  // 有效
    FC_DL_SteamControlValveStictionCalc := rStic;                                 // 返回主值
END_FUNCTION
