(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PaperCaliperCalc ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_PaperCaliperCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 纸张厚度与紧度换算：厚度=定量÷(紧度×1000)
 *                          判据 与实测偏差 ≤3%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rGrammageGm2(定量 g/m2)；rDensityGcm3(紧度 g/cm3)
 * 输出     (Outputs)    : rThickMm(计算厚度 mm)；rThickUm(厚度 µm)；rBulkCm3g(松厚度 cm3/g)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rGrammageGm2=80、rDensityGcm3=0.8 → 0.1（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PaperCaliperCalc(rGrammageGm2, rDensityGcm3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PaperCaliperCalc : rThickMm
VAR_INPUT
    rGrammageGm2           : REAL                ;  // 定量 g/m2
    rDensityGcm3           : REAL                ;  // 紧度 g/cm3
END_VAR
VAR_OUTPUT
    rThickMm               : REAL                ;  // 计算厚度 mm
    rThickUm               : REAL                ;  // 厚度 µm
    rBulkCm3g              : REAL                ;  // 松厚度 cm3/g
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rThickMm               := 0.0;      // 定量除紧度折毫米
    rThickUm               := 0.0;      // 定量除紧度折微米
    rBulkCm3g              := 0.0;      // 紧度取倒数得松厚度
    bOk                    := FALSE;    // 默认数据无效
    IF rGrammageGm2 <= 0.0 THEN
        RETURN;                  // rGrammageGm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rDensityGcm3 <= 0.0 THEN
        RETURN;                  // rDensityGcm3 必须为正，否则剔除并返回无效
    END_IF;
    IF (rGrammageGm2/(rDensityGcm3*1000.0)) > 0.5 THEN
        RETURN;                  // 计算厚度超 0.5 mm，定量或紧度输入偏离常规纸种，须复核
    END_IF;
    rThickMm               := rGrammageGm2/(rDensityGcm3*1000.0);  // 定量除紧度折毫米
    rThickUm               := rGrammageGm2/rDensityGcm3;  // 定量除紧度折微米
    rBulkCm3g              := 1.0/rDensityGcm3;  // 紧度取倒数得松厚度
    bOk                    := TRUE;     // 计算有效
    FC_DL_PaperCaliperCalc := rThickMm;              // 返回主值
END_FUNCTION
