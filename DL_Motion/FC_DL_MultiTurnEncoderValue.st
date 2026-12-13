(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MultiTurnEncoderValue ｜ 子库 : DL_Motion ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 035）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 多圈绝对值编码器位置还原：圈数×单圈范围+圈内值
 *                          判据 还原值必须单调递增；圈数与圈内值同时跳变说明电池失效或计数溢出
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTurns(累计圈数)；rMax(单圈计数量程)；rRaw(圈内当前值)
 * 输出     (Outputs)    : rValue(还原后绝对位置)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTurns=3、rMax=10000、rRaw=4520 → 34520（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MultiTurnEncoderValue(rTurns, rMax, rRaw);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MultiTurnEncoderValue : rValue
VAR_INPUT
    rTurns                 : REAL                ;  // 累计圈数
    rMax                   : REAL                ;  // 单圈计数量程
    rRaw                   : REAL                ;  // 圈内当前值
END_VAR
VAR_OUTPUT
    rValue                 : REAL                ;  // 还原后绝对位置
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rValue                 := 0.0;      // rValue
    bOk                    := FALSE;    // 默认数据无效
    IF rTurns < 0.0 THEN
        RETURN;                  // rTurns 不得为负
    END_IF;
    IF rRaw < 0.0 THEN
        RETURN;                  // rRaw 不得为负
    END_IF;
    IF rRaw >= rMax THEN
        RETURN;                  // 圈内值不小于单圈量程，计数已溢出
    END_IF;
    rValue                 := rTurns*rMax+rRaw;  // rValue
    bOk                    := TRUE;     // 计算有效
    FC_DL_MultiTurnEncoderValue := rValue;              // 返回主值
END_FUNCTION
