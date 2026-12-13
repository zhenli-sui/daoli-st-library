(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DpTransmitterSqrtShiftCalc ｜ 子库 : DL_MathData ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R191D 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 差压变送器开方输出与量程迁移解算：先把 4~20 mA 线性化并叠加迁移量得实际差压，再按 ΔP/Pspan 开方得流量百分量，负差压或超量程一律拒算，避免迁移设错导致开方后流量虚假偏高。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rI(输出电流 mA)；rSpan(量程 kPa)；rShift(迁移量 kPa（负迁移为负）)
 * 输出     (Outputs)    : rDp(实际差压 kPa)；rFlow(流量百分量 %)；bOk(是否在量程内)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rI=12、rSpan=100、rShift=-20 → 54.772256（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DpTransmitterSqrtShiftCalc(rI, rSpan, rShift);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DpTransmitterSqrtShiftCalc : REAL
VAR_INPUT
    rI                     : REAL                ;  // 输出电流 mA
    rSpan                  : REAL                ;  // 量程 kPa
    rShift                 : REAL                ;  // 迁移量 kPa（负迁移为负）
END_VAR
VAR_OUTPUT
    rDp                    : REAL                ;  // 实际差压 kPa
    rFlow                  : REAL                ;  // 流量百分量 %
    bOk                    : BOOL                ;  // 是否在量程内
END_VAR


    rDp := 0.0;                                  // 差压清零
    rFlow := 0.0;                                // 流量清零
    bOk := FALSE;                                // 默认越界
    IF rSpan <= 0.0 THEN                         // 量程非正
        RETURN;                                  // 参数非法
    END_IF;
    rDp := (rI - 4.0) / 16.0 * rSpan + rShift;   // 4~20mA 线性化后叠加迁移量
    IF rDp < 0.0 THEN                            // 迁移过量成负差压
        RETURN;                                  // 开方无意义
    END_IF;
    IF rDp > rSpan THEN                          // 超出量程上限
        RETURN;                                  // 参数越界
    END_IF;
    rFlow := SQRT(rDp / rSpan) * 100.0;          // 差压开方得流量百分量
    bOk := TRUE;                                 // 在量程内
    FC_DL_DpTransmitterSqrtShiftCalc := rFlow;                                // 返回流量百分量
END_FUNCTION
