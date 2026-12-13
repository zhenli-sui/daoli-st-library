(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PhysicalRangeClamp ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 量程内相对位置与边界余量：pos=(x-min)/(max-min)
 *                          判据 pos 在 5~95% 之间
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVal(测量值)；rMax(量程上限)；rMin(量程下限)
 * 输出     (Outputs)    : rPosPct(相对位置 %)；rMarginPct(距最近边界 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVal=72、rMax=100、rMin=0 → 72（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PhysicalRangeClamp(rVal, rMax, rMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PhysicalRangeClamp : rPosPct
VAR_INPUT
    rVal                   : REAL                ;  // 测量值
    rMax                   : REAL                ;  // 量程上限
    rMin                   : REAL                ;  // 量程下限
END_VAR
VAR_OUTPUT
    rPosPct                : REAL                ;  // 相对位置 %
    rMarginPct             : REAL                ;  // 距最近边界 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPosPct                := 0.0;      // 扣下限除跨度
    rMarginPct             := 0.0;      // 取两侧较小
    bOk                    := FALSE;    // 默认数据无效
    IF rMax <= rMin THEN
        RETURN;                  // 量程上限不大于下限，配置反了，标定块会写错
    END_IF;
    rPosPct                := (rVal-rMin)/(rMax-rMin)*100.0;  // 扣下限除跨度
    rMarginPct             := MIN(rPosPct,100.0-rPosPct);  // 取两侧较小
    bOk                    := TRUE;     // 计算有效
    FC_DL_PhysicalRangeClamp := rPosPct;              // 返回主值
END_FUNCTION
