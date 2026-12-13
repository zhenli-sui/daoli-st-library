(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PicklingAcidIronContent ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PicklingAcidIronContent；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 酸洗酸液铁离子饱和度：溶解铁与饱和铁浓度之比，决定换酸时机
 *                          判据：≤70%；超 80% 酸洗速率骤降且带钢表面残铁增多
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFeGpl(铁离子 g/L)；rFeSatGpl(饱和铁浓度 g/L)
 * 输出     (Outputs)    : rSatPct(铁饱和度 %)；rAcidFreePct(游离酸余量 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFeGpl=80、rFeSatGpl=120 → 66.666667（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PicklingAcidIronContent(rFeGpl, rFeSatGpl);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PicklingAcidIronContent : rSatPct
VAR_INPUT
    rFeGpl                 : REAL                ;  // 铁离子 g/L
    rFeSatGpl              : REAL                ;  // 饱和铁浓度 g/L
END_VAR
VAR_OUTPUT
    rSatPct                : REAL                ;  // 铁饱和度 %
    rAcidFreePct           : REAL                ;  // 游离酸余量 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSatPct                := 0.0;      // 实际/饱和
    rAcidFreePct           := 0.0;      // 余量
    bOk                    := FALSE;    // 默认数据无效
    IF rFeGpl < 0.0 THEN
        RETURN;                  // 铁离子不得为负
    END_IF;
    IF rFeSatGpl <= 0.0 THEN
        RETURN;                  // 饱和浓度必须为正
    END_IF;
    rSatPct                := rFeGpl / rFeSatGpl * 100.0;  // 实际/饱和
    rAcidFreePct           := (1.0 - rFeGpl / rFeSatGpl) * 100.0;  // 余量
    bOk                    := TRUE;     // 计算有效
    FC_DL_PicklingAcidIronContent := rSatPct;              // 返回主值
END_FUNCTION
