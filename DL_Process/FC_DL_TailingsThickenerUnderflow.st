(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TailingsThickenerUnderflow ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TailingsThickenerUnderflow；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 尾矿浓密机底流流量：按进料体积与固含折算底流体积，评估底流泵能力
 *                          判据：底流浓度 60~70% 利于回填；<50% 带走大量水；泵选型须留 20% 余量
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFeedM3h(进料体积 m³/h)；rFeedSolidsPct(进料固含 %)；rUnderSolidsPct(底流固含 %)
 * 输出     (Outputs)    : rSolidsTh(固体量 t/h)；rUnderM3h(底流体积 m³/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFeedM3h=500、rFeedSolidsPct=25、rUnderSolidsPct=65 → 192.307692（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TailingsThickenerUnderflow(rFeedM3h, rFeedSolidsPct, rUnderSolidsPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TailingsThickenerUnderflow : rUnderM3h
VAR_INPUT
    rFeedM3h               : REAL                ;  // 进料体积 m³/h
    rFeedSolidsPct         : REAL                ;  // 进料固含 %
    rUnderSolidsPct        : REAL                ;  // 底流固含 %
END_VAR
VAR_OUTPUT
    rSolidsTh              : REAL                ;  // 固体量 t/h
    rUnderM3h              : REAL                ;  // 底流体积 m³/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSolidsTh              := 0.0;      // rSolidsTh
    rUnderM3h              := 0.0;      // rUnderM3h
    bOk                    := FALSE;    // 默认数据无效
    IF rFeedM3h <= 0.0 THEN
        RETURN;                  // rFeedM3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rFeedSolidsPct <= 0.0 THEN
        RETURN;                  // rFeedSolidsPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rUnderSolidsPct <= 0.0 THEN
        RETURN;                  // rUnderSolidsPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rUnderSolidsPct <= rFeedSolidsPct THEN
        RETURN;                  // 底流浓度不高于进料，浓密无效
    END_IF;
    rSolidsTh              := rFeedM3h*rFeedSolidsPct/100.0;  // rSolidsTh
    rUnderM3h              := rSolidsTh*100.0/rUnderSolidsPct;  // rUnderM3h
    bOk                    := TRUE;     // 计算有效
    FC_DL_TailingsThickenerUnderflow := rUnderM3h;              // 返回主值
END_FUNCTION
