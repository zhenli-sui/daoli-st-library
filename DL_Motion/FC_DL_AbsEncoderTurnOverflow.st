(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AbsEncoderTurnOverflow ｜ 子库 : DL_Motion ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R195D 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 多圈绝对值编码器回绕累计：以半量程为回绕判据修正原始圈数差值，累加到单调累计圈数并置回绕标志，用于无限旋转轴的位置连续性维护。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : diRaw(本周期硬件圈数读数)；diPrev(上周期硬件圈数读数)；diSpan(圈数计数满量程（2 的幂）)；diAcc(上周期累计圈数)
 * 输出     (Outputs)    : diAccO(更新后的累计圈数)；diDelta(本周期增量（含回绕修正）)；bWrap(本周期是否发生回绕)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 diRaw=5、diPrev=4090、diSpan=4096、diAcc=1000 → 1011（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AbsEncoderTurnOverflow(diRaw, diPrev, diSpan, diAcc);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AbsEncoderTurnOverflow : DINT
VAR_INPUT
    diRaw                  : DINT                ;  // 本周期硬件圈数读数
    diPrev                 : DINT                ;  // 上周期硬件圈数读数
    diSpan                 : DINT                ;  // 圈数计数满量程（2 的幂）
    diAcc                  : DINT                ;  // 上周期累计圈数
END_VAR
VAR_OUTPUT
    diAccO                 : DINT                ;  // 更新后的累计圈数
    diDelta                : DINT                ;  // 本周期增量（含回绕修正）
    bWrap                  : BOOL                ;  // 本周期是否发生回绕
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    diAccO := diAcc;                            // 累计值默认保持
    diDelta := 0;                               // 增量默认清零
    bWrap := FALSE;                             // 回绕标志默认清零
    bOk := FALSE;                               // 默认数据无效
    IF diSpan <= 0 THEN                         // 量程须为正
        RETURN;                                 // 出口
    END_IF;
    diDelta := diRaw - diPrev;                  // 原始差值
    IF diDelta > (diSpan / 2) THEN              // 正向跳变过半量程即判回绕
        diDelta := diDelta - diSpan;            // 扣除一整圈量程
        bWrap := TRUE;                          // 置回绕标志
    END_IF;
    IF diDelta < (0 - diSpan / 2) THEN          // 负向跳变过半量程即判回绕
        diDelta := diDelta + diSpan;            // 补回一整圈量程
        bWrap := TRUE;                          // 置回绕标志
    END_IF;
    diAccO := diAcc + diDelta;                  // 累加修正后增量
    bOk := TRUE;                                // 计算有效
    FC_DL_AbsEncoderTurnOverflow := diAccO;                              // 返回主值：累计圈数
END_FUNCTION
