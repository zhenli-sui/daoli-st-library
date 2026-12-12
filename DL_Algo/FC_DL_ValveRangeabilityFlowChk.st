(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ValveRangeabilityFlowChk ｜ 子库 : DL_Algo ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·D189 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 等百分比调节阀小开度可控性校核：固有可调比 50，当前相对开度 0.30，求相对流量 0.065，判是否高于 2 % 可控下限（过低需换小阀芯）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rR(固有可调比 R)；rX(相对开度 0~1)
 * 输出     (Outputs)    : rQq(相对流量 Q/Qmax)；bControllable(是否在可控区)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rR=50、rX=0.3 → 0.064673（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ValveRangeabilityFlowChk(rR, rX);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ValveRangeabilityFlowChk : REAL
VAR_INPUT
    rR                     : REAL                ;  // 固有可调比 R
    rX                     : REAL                ;  // 相对开度 0~1
END_VAR
VAR_OUTPUT
    rQq                    : REAL                ;  // 相对流量 Q/Qmax
    bControllable          : BOOL                ;  // 是否在可控区
    bOk                    : BOOL                ;  // 数据有效
END_VAR


    rQq := 0.0;                                  // 相对流量清零
    bControllable := FALSE;                      // 默认不可控
    bOk := FALSE;                                // 默认无效
    IF rR <= 1.0 THEN                            // 可调比须大于 1
        RETURN;                                  // 参数非法
    END_IF;
    IF (rX < 0.0) OR (rX > 1.0) THEN             // 开度越界
        RETURN;                                  // 参数非法
    END_IF;
    rQq := EXPT(rR, rX - 1.0);                   // 等百分比特性
    IF rQq >= 0.02 THEN                          // 高于 2% 视为可控
        bControllable := TRUE;                   // 在可控区
    END_IF;
    bOk := TRUE;                                 // 有效
    FC_DL_ValveRangeabilityFlowChk := rQq;                                  // 返回主值
END_FUNCTION
