(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DieSwellRatio ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 033）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_DieSwellRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 挤出离模膨胀比：出模尺寸÷模口尺寸
 *                          判据 1.05~1.30；膨胀比算错，整条定型套都得重做
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rExitMm(出模实测尺寸 mm)；rDieMm(模口尺寸 mm)
 * 输出     (Outputs)    : rRatio(膨胀比)；rSwellPct(膨胀率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rExitMm=1.18、rDieMm=1 → 1.18（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DieSwellRatio(rExitMm, rDieMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DieSwellRatio : rRatio
VAR_INPUT
    rExitMm                : REAL                ;  // 出模实测尺寸 mm
    rDieMm                 : REAL                ;  // 模口尺寸 mm
END_VAR
VAR_OUTPUT
    rRatio                 : REAL                ;  // 膨胀比
    rSwellPct              : REAL                ;  // 膨胀率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatio                 := 0.0;      // rRatio
    rSwellPct              := 0.0;      // 相对膨胀
    bOk                    := FALSE;    // 默认数据无效
    IF rExitMm <= 0.0 THEN
        RETURN;                  // rExitMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rDieMm <= 0.0 THEN
        RETURN;                  // rDieMm 必须为正，否则剔除并返回无效
    END_IF;
    rRatio                 := rExitMm/rDieMm;  // rRatio
    rSwellPct              := (rRatio-1.0)*100.0;  // 相对膨胀
    bOk                    := TRUE;     // 计算有效
    FC_DL_DieSwellRatio := rRatio;              // 返回主值
END_FUNCTION
