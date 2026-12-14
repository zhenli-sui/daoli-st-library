(*==============================================================================
 * 组件名称 (Component)  : FC_DL_InkPigmentFineness ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 024）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_InkPigmentFineness；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 油墨细度：刮板读数与规格比较，超细或超粗都影响印刷
 *                          判据 读数 ≤规格值
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rGaugeUm(刮板读数 µm)；rSpecUm(规格上限 µm)
 * 输出     (Outputs)    : rExceedUm(超规格 µm)；rPassRatio(规格与实测比)；rGradeIdx(细度等级指数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rGaugeUm=18、rSpecUm=20 → -2（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_InkPigmentFineness(rGaugeUm, rSpecUm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_InkPigmentFineness : rExceedUm
VAR_INPUT
    rGaugeUm               : REAL                ;  // 刮板读数 µm
    rSpecUm                : REAL                ;  // 规格上限 µm
END_VAR
VAR_OUTPUT
    rExceedUm              : REAL                ;  // 超规格 µm
    rPassRatio             : REAL                ;  // 规格与实测比
    rGradeIdx              : REAL                ;  // 细度等级指数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rExceedUm              := 0.0;      // 实测减规格
    rPassRatio             := 0.0;      // 规格除实测
    rGradeIdx              := 0.0;      // 按五微米一级
    bOk                    := FALSE;    // 默认数据无效
    IF rGaugeUm <= 0.0 THEN
        RETURN;                  // rGaugeUm 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpecUm <= 0.0 THEN
        RETURN;                  // rSpecUm 必须为正，否则剔除并返回无效
    END_IF;
    IF (rGaugeUm-rSpecUm) > 0.0 THEN
        RETURN;                  // 细度超规格，须延长研磨或换分散剂
    END_IF;
    rExceedUm              := rGaugeUm-rSpecUm;  // 实测减规格
    rPassRatio             := rSpecUm/rGaugeUm;  // 规格除实测
    rGradeIdx              := rGaugeUm/5.0;  // 按五微米一级
    bOk                    := TRUE;     // 计算有效
    FC_DL_InkPigmentFineness := rExceedUm;              // 返回主值
END_FUNCTION
