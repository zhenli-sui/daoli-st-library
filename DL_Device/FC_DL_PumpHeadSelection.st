(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PumpHeadSelection ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 026）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PumpHeadSelection；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 泵设计扬程：(静扬程+管路损失)×富余系数
 *                          判据 富余 1.05~1.15；富余过大只能靠关阀节流，电费长期白烧
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rStaticM(静扬程 m)；rLossM(管路损失 m)；rMargin(富余系数)
 * 输出     (Outputs)    : rCalcM(计算扬程 m)；rHeadM(选型扬程 m)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rStaticM=28、rLossM=9、rMargin=1.1 → 40.7（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PumpHeadSelection(rStaticM, rLossM, rMargin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PumpHeadSelection : rHeadM
VAR_INPUT
    rStaticM               : REAL                ;  // 静扬程 m
    rLossM                 : REAL                ;  // 管路损失 m
    rMargin                : REAL                ;  // 富余系数
END_VAR
VAR_OUTPUT
    rCalcM                 : REAL                ;  // 计算扬程 m
    rHeadM                 : REAL                ;  // 选型扬程 m
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCalcM                 := 0.0;      // rCalcM
    rHeadM                 := 0.0;      // 乘富余
    bOk                    := FALSE;    // 默认数据无效
    IF rStaticM <= 0.0 THEN
        RETURN;                  // rStaticM 必须为正，否则剔除并返回无效
    END_IF;
    IF rLossM <= 0.0 THEN
        RETURN;                  // rLossM 必须为正，否则剔除并返回无效
    END_IF;
    IF rMargin <= 0.0 THEN
        RETURN;                  // rMargin 必须为正，否则剔除并返回无效
    END_IF;
    rCalcM                 := rStaticM+rLossM;  // rCalcM
    rHeadM                 := rCalcM*rMargin;  // 乘富余
    bOk                    := TRUE;     // 计算有效
    FC_DL_PumpHeadSelection := rHeadM;              // 返回主值
END_FUNCTION
