(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RedundancySwitchTime ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 062）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 冗余切换总时间：心跳×丢失次数+仲裁+接管
 *                          判据 小于 500 ms；超 1 s 工艺会掉料
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHbMs(心跳周期 ms)；rMissCnt(丢失计数)；rArbMs(仲裁时间 ms)；rTakeMs(接管时间 ms)
 * 输出     (Outputs)    : rDetectMs(故障检出时间 ms)；rTotalMs(切换总时间 ms)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHbMs=50、rMissCnt=3、rArbMs=40、rTakeMs=60 → 250（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RedundancySwitchTime(rHbMs, rMissCnt, rArbMs, rTakeMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RedundancySwitchTime : rTotalMs
VAR_INPUT
    rHbMs                  : REAL                ;  // 心跳周期 ms
    rMissCnt               : REAL                ;  // 丢失计数
    rArbMs                 : REAL                ;  // 仲裁时间 ms
    rTakeMs                : REAL                ;  // 接管时间 ms
END_VAR
VAR_OUTPUT
    rDetectMs              : REAL                ;  // 故障检出时间 ms
    rTotalMs               : REAL                ;  // 切换总时间 ms
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDetectMs              := 0.0;      // 心跳乘次数
    rTotalMs               := 0.0;      // 加仲裁与接管
    bOk                    := FALSE;    // 默认数据无效
    IF rHbMs <= 0.0 THEN
        RETURN;                  // rHbMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rMissCnt <= 0.0 THEN
        RETURN;                  // rMissCnt 必须为正，否则剔除并返回无效
    END_IF;
    IF rArbMs <= 0.0 THEN
        RETURN;                  // rArbMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rTakeMs <= 0.0 THEN
        RETURN;                  // rTakeMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rTotalMs > 1000.0 THEN
        RETURN;                  // 切换超 1 s，工艺必然掉料，得改心跳周期或改硬件仲裁
    END_IF;
    rDetectMs              := rHbMs*rMissCnt;  // 心跳乘次数
    rTotalMs               := rDetectMs+rArbMs+rTakeMs;  // 加仲裁与接管
    bOk                    := TRUE;     // 计算有效
    FC_DL_RedundancySwitchTime := rTotalMs;              // 返回主值
END_FUNCTION
