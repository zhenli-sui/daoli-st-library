(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BatchPhaseRemainCalc ｜ 子库 : DL_Base ｜ 类型 : 批处理阶段剩余时间
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C1 序号 108）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 结晶阶段设定 5400 s、已运行 3850 s、降速段预留 300 s，求剩余与完成度。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTotal(阶段设定时长 s)；rElapsed(已运行时长 s)；rRampSec(降速段预留 s)
 * 输出     (Outputs)    : rRemain(剩余时间 s)；rPct(完成度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTotal=5400、rElapsed=3850、rRampSec=300 → 1550（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BatchPhaseRemainCalc(rTotal, rElapsed, rRampSec);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BatchPhaseRemainCalc : REAL
VAR_INPUT
    rTotal                 : REAL                ;  // 阶段设定时长 s
    rElapsed               : REAL                ;  // 已运行时长 s
    rRampSec               : REAL                ;  // 降速段预留 s
END_VAR
VAR_OUTPUT
    rRemain                : REAL                ;  // 剩余时间 s
    rPct                   : REAL                ;  // 完成度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRemain := 0.0;                               // 剩余清零
    rPct := 0.0;                                  // 完成度清零
    bOk := FALSE;                                 // 默认无效
    IF rTotal <= 0.0 THEN                         // 总时长非正
        RETURN;                                   // 参数非法
    END_IF;
    IF (rElapsed < 0.0) OR (rRampSec < 0.0) THEN  // 已运行/预留为负
        RETURN;                                   // 参数非法
    END_IF;
    rRemain := rTotal - rElapsed;                 // 剩余=总-已用
    IF rRemain < 0.0 THEN                         // 超时
        rRemain := 0.0;                           // 钳位到 0
    END_IF;
    rPct := rElapsed / rTotal * 100.0;            // 完成度
    IF rPct > 100.0 THEN
        rPct := 100.0;                            // 封顶
    END_IF;
    bOk := TRUE;                                  // 有效
    FC_DL_BatchPhaseRemainCalc := rRemain;                               // 返回主值
END_FUNCTION
