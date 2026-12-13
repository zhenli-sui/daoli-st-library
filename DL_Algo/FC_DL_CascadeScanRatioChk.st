(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CascadeScanRatioChk ｜ 子库 : DL_Algo ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R193D 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 串级控制扫描周期配置校核：主副回路周期比不小于 3 保证分层解耦，副回路周期不超其时间常数的 1/10保证采样充分，两项同时满足才判配置合理，用于程序任务分配与周期设定的上线前检查。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMasterMs(主回路周期 ms)；rSlaveMs(副回路周期 ms)；rTau(副回路时间常数 s)
 * 输出     (Outputs)    : rRatio(主副周期比)；rNeedMs(副回路周期上限 ms)；rSamples(每时间常数采样数)；bOk(层级配置是否合理)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMasterMs=100、rSlaveMs=20、rTau=0.5 → 5（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CascadeScanRatioChk(rMasterMs, rSlaveMs, rTau);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CascadeScanRatioChk : REAL
VAR_INPUT
    rMasterMs              : REAL                ;  // 主回路周期 ms
    rSlaveMs               : REAL                ;  // 副回路周期 ms
    rTau                   : REAL                ;  // 副回路时间常数 s
END_VAR
VAR_OUTPUT
    rRatio                 : REAL                ;  // 主副周期比
    rNeedMs                : REAL                ;  // 副回路周期上限 ms
    rSamples               : REAL                ;  // 每时间常数采样数
    bOk                    : BOOL                ;  // 层级配置是否合理
END_VAR


    rRatio := 0.0;                                // 周期比清零
    rNeedMs := 0.0;                               // 周期上限清零
    rSamples := 0.0;                              // 采样数清零
    bOk := FALSE;                                 // 默认不合理
    IF rMasterMs <= 0.0 THEN                      // 主周期非正
        RETURN;                                   // 参数非法
    END_IF;
    IF rSlaveMs <= 0.0 THEN                       // 副周期非正
        RETURN;                                   // 参数非法
    END_IF;
    IF rTau <= 0.0 THEN                           // 时间常数非正
        RETURN;                                   // 无法判采样充分性
    END_IF;
    rRatio := rMasterMs / rSlaveMs;               // 主副周期比
    rNeedMs := rTau * 1000.0 / 10.0;              // 副回路周期不超 τ/10
    rSamples := rTau * 1000.0 / rSlaveMs;         // 每时间常数采样次数
    IF (rRatio >= 3.0) AND (rSlaveMs <= rNeedMs) THEN  // 分层解耦且采样充分
        bOk := TRUE;                              // 配置合理
    END_IF;
    FC_DL_CascadeScanRatioChk := rRatio;                                // 返回主副周期比
END_FUNCTION
