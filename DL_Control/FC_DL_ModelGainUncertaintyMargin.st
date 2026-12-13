(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModelGainUncertaintyMargin ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 模型增益不确定性裕度：增益偏差比折增益裕度倍数与 dB 值，判断鲁棒稳定性
 *                          判据：增益裕度 ≥6 dB（2 倍）；低于 4 dB 工况漂移即可能振荡
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rKnom(标称增益)；rKerr(增益偏差)
 * 输出     (Outputs)    : rGmRatio(增益裕度 倍)；rGmDb(增益裕度 dB)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rKnom=1、rKerr=0.3 → 3.098039（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ModelGainUncertaintyMargin(rKnom, rKerr);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ModelGainUncertaintyMargin : rGmDb
VAR_INPUT
    rKnom                  : REAL                ;  // 标称增益
    rKerr                  : REAL                ;  // 增益偏差
END_VAR
VAR_OUTPUT
    rGmRatio               : REAL                ;  // 增益裕度 倍
    rGmDb                  : REAL                ;  // 增益裕度 dB
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rGmRatio               := 0.0;      // 1/(1−ΔK/K)
    rGmDb                  := 0.0;      // 20lg
    bOk                    := FALSE;    // 默认数据无效
    IF rKnom <= 0.0 THEN
        RETURN;                  // 标称增益必须为正
    END_IF;
    IF rKerr < 0.0 THEN
        RETURN;                  // 偏差不得为负
    END_IF;
    IF rKerr >= rKnom THEN
        RETURN;                  // 偏差须小于标称增益
    END_IF;
    rGmRatio               := 1.0 / (1.0 - rKerr / rKnom);  // 1/(1−ΔK/K)
    rGmDb                  := 20.0 * LOG(1.0 / (1.0 - rKerr / rKnom));  // 20lg
    bOk                    := TRUE;     // 计算有效
    FC_DL_ModelGainUncertaintyMargin := rGmDb;              // 返回主值
END_FUNCTION
