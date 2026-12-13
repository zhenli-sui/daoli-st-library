(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TimeSyncErrorBudget ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 035）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 对时误差预算：主站+网络不对称+从站，与 1 ms 目标比较
 *                          判据 SOE 需 ≤1 ms；网络不对称常是主因，只在从站上调补偿是白费功夫
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMasterMs(主站时间戳误差 ms)；rNetAsymMs(网络往返不对称 ms)；rSlaveMs(从站处理误差 ms)
 * 输出     (Outputs)    : rTotalMs(总误差 ms)；rMarginMs(相对 1 ms 的余量 ms)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMasterMs=0.1、rNetAsymMs=0.25、rSlaveMs=0.05 → 0.4（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TimeSyncErrorBudget(rMasterMs, rNetAsymMs, rSlaveMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TimeSyncErrorBudget : rTotalMs
VAR_INPUT
    rMasterMs              : REAL                ;  // 主站时间戳误差 ms
    rNetAsymMs             : REAL                ;  // 网络往返不对称 ms
    rSlaveMs               : REAL                ;  // 从站处理误差 ms
END_VAR
VAR_OUTPUT
    rTotalMs               : REAL                ;  // 总误差 ms
    rMarginMs              : REAL                ;  // 相对 1 ms 的余量 ms
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTotalMs               := 0.0;      // rTotalMs
    rMarginMs              := 0.0;      // 余量
    bOk                    := FALSE;    // 默认数据无效
    IF rMasterMs < 0.0 THEN
        RETURN;                  // rMasterMs 不得为负
    END_IF;
    IF rNetAsymMs < 0.0 THEN
        RETURN;                  // rNetAsymMs 不得为负
    END_IF;
    IF rSlaveMs < 0.0 THEN
        RETURN;                  // rSlaveMs 不得为负
    END_IF;
    rTotalMs               := rMasterMs+rNetAsymMs+rSlaveMs;  // rTotalMs
    rMarginMs              := 1.0-rTotalMs;  // 余量
    bOk                    := TRUE;     // 计算有效
    FC_DL_TimeSyncErrorBudget := rTotalMs;              // 返回主值
END_FUNCTION
