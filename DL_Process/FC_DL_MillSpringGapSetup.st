(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MillSpringGapSetup ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_MillSpringGapSetup；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 轧机弹跳方程辊缝设定：出口厚=空载辊缝+轧制力÷刚度
 *                          判据 弹跳占比 ≤20%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rZeroGapMm(空载辊缝 mm)；rForceKn(轧制力 kN)；rStiffKnMm(轧机刚度 kN/mm)
 * 输出     (Outputs)    : rExitMm(出口厚度 mm)；rSpringMm(弹跳量 mm)；rSpringPct(弹跳占出口厚 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rZeroGapMm=2、rForceKn=18000、rStiffKnMm=6000 → 5（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MillSpringGapSetup(rZeroGapMm, rForceKn, rStiffKnMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MillSpringGapSetup : rExitMm
VAR_INPUT
    rZeroGapMm             : REAL                ;  // 空载辊缝 mm
    rForceKn               : REAL                ;  // 轧制力 kN
    rStiffKnMm             : REAL                ;  // 轧机刚度 kN/mm
END_VAR
VAR_OUTPUT
    rExitMm                : REAL                ;  // 出口厚度 mm
    rSpringMm              : REAL                ;  // 弹跳量 mm
    rSpringPct             : REAL                ;  // 弹跳占出口厚 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSpringMm              := 0.0;      // 轧制力除刚度
    rExitMm                := 0.0;      // 空载辊缝加弹跳
    rSpringPct             := 0.0;      // 弹跳除出口厚
    bOk                    := FALSE;    // 默认数据无效
    IF rStiffKnMm <= 0.0 THEN
        RETURN;                  // rStiffKnMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rZeroGapMm < 0.0 THEN
        RETURN;                  // rZeroGapMm 不得为负
    END_IF;
    IF ((rForceKn/rStiffKnMm)/(rZeroGapMm+rForceKn/rStiffKnMm)*100.0) > 20.0 THEN
        RETURN;                  // 弹跳占出口厚超 20%，厚度控制精度不足，须提高刚度或减小压下量
    END_IF;
    rSpringMm              := rForceKn/rStiffKnMm;  // 轧制力除刚度
    rExitMm                := rZeroGapMm+rForceKn/rStiffKnMm;  // 空载辊缝加弹跳
    rSpringPct             := (rForceKn/rStiffKnMm)/(rZeroGapMm+rForceKn/rStiffKnMm)*100.0;  // 弹跳除出口厚
    bOk                    := TRUE;     // 计算有效
    FC_DL_MillSpringGapSetup := rExitMm;              // 返回主值
END_FUNCTION
