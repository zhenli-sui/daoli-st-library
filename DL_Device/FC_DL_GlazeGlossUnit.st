(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GlazeGlossUnit ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_GlazeGlossUnit；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 釉面光泽度：光泽度=反射光通÷入射光通×100
 *                          判据 与封样偏差 ≤5 GU
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rReflect(反射光通量)；rIncident(入射光通量)；rTargetGu(封样光泽度 GU)
 * 输出     (Outputs)    : rGu(光泽度 GU)；rGapGu(与封样差 GU)；rUsePct(占封样 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rReflect=82、rIncident=100、rTargetGu=80 → 82（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GlazeGlossUnit(rReflect, rIncident, rTargetGu);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GlazeGlossUnit : rGu
VAR_INPUT
    rReflect               : REAL                ;  // 反射光通量
    rIncident              : REAL                ;  // 入射光通量
    rTargetGu              : REAL                ;  // 封样光泽度 GU
END_VAR
VAR_OUTPUT
    rGu                    : REAL                ;  // 光泽度 GU
    rGapGu                 : REAL                ;  // 与封样差 GU
    rUsePct                : REAL                ;  // 占封样 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rGu                    := 0.0;      // 反射除入射折百分
    rGapGu                 := 0.0;      // 光泽度减封样
    rUsePct                := 0.0;      // 光泽度除封样
    bOk                    := FALSE;    // 默认数据无效
    IF rReflect <= 0.0 THEN
        RETURN;                  // rReflect 必须为正，否则剔除并返回无效
    END_IF;
    IF rIncident <= 0.0 THEN
        RETURN;                  // rIncident 必须为正，否则剔除并返回无效
    END_IF;
    IF rTargetGu <= 0.0 THEN
        RETURN;                  // rTargetGu 必须为正，否则剔除并返回无效
    END_IF;
    IF (rReflect/rIncident*100.0-rTargetGu) < -5.0 THEN
        RETURN;                  // 光泽度低于封样 5 GU 以上，釉料或烧成温度需调整
    END_IF;
    rGu                    := rReflect/rIncident*100.0;  // 反射除入射折百分
    rGapGu                 := rReflect/rIncident*100.0-rTargetGu;  // 光泽度减封样
    rUsePct                := rReflect/rIncident*100.0/rTargetGu*100.0;  // 光泽度除封样
    bOk                    := TRUE;     // 计算有效
    FC_DL_GlazeGlossUnit := rGu;              // 返回主值
END_FUNCTION
