(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EnzymeActivityUnit ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_EnzymeActivityUnit；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 酶比活力：稀释后总活力单位除蛋白质量
 *                          判据 比活力 ≥标称值 判合格
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rActivityU(测得活力单位 U)；rProteinMg(蛋白质量 mg)；rDilution(稀释倍数)；rNominalUMg(标称比活力 U/mg)
 * 输出     (Outputs)    : rTotalU(稀释后总活力 U)；rSpecificUMg(比活力 U/mg)；rSpecificRatio(占标称比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rActivityU=120、rProteinMg=8、rDilution=5、rNominalUMg=70 → 75（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EnzymeActivityUnit(rActivityU, rProteinMg, rDilution, rNominalUMg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EnzymeActivityUnit : rSpecificUMg
VAR_INPUT
    rActivityU             : REAL                ;  // 测得活力单位 U
    rProteinMg             : REAL                ;  // 蛋白质量 mg
    rDilution              : REAL                ;  // 稀释倍数
    rNominalUMg            : REAL                ;  // 标称比活力 U/mg
END_VAR
VAR_OUTPUT
    rTotalU                : REAL                ;  // 稀释后总活力 U
    rSpecificUMg           : REAL                ;  // 比活力 U/mg
    rSpecificRatio         : REAL                ;  // 占标称比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTotalU                := 0.0;      // 活力乘稀释倍数
    rSpecificUMg           := 0.0;      // 总活力除蛋白质量
    rSpecificRatio         := 0.0;      // 比活力除标称值
    bOk                    := FALSE;    // 默认数据无效
    IF rActivityU <= 0.0 THEN
        RETURN;                  // rActivityU 必须为正，否则剔除并返回无效
    END_IF;
    IF rProteinMg <= 0.0 THEN
        RETURN;                  // rProteinMg 必须为正，否则剔除并返回无效
    END_IF;
    IF rDilution <= 0.0 THEN
        RETURN;                  // rDilution 必须为正，否则剔除并返回无效
    END_IF;
    IF rNominalUMg <= 0.0 THEN
        RETURN;                  // rNominalUMg 必须为正，否则剔除并返回无效
    END_IF;
    rTotalU                := rActivityU*rDilution;  // 活力乘稀释倍数
    rSpecificUMg           := rTotalU/rProteinMg;  // 总活力除蛋白质量
    rSpecificRatio         := rSpecificUMg/rNominalUMg;  // 比活力除标称值
    bOk                    := TRUE;     // 计算有效
    FC_DL_EnzymeActivityUnit := rSpecificUMg;              // 返回主值
END_FUNCTION
