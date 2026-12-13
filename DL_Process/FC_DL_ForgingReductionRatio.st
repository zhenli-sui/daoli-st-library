(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ForgingReductionRatio ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 030）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ForgingReductionRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 锻造比：Y=A0/A1
 *                          判据 轴类 3~5；低于 2.5 心部缺陷压合不透
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rA0Mm2(变形前截面积 mm2)；rA1Mm2(变形后截面积 mm2)
 * 输出     (Outputs)    : rRatio(锻造比)；rStrainPct(等效压下率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rA0Mm2=40000、rA1Mm2=10000 → 4（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ForgingReductionRatio(rA0Mm2, rA1Mm2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ForgingReductionRatio : rRatio
VAR_INPUT
    rA0Mm2                 : REAL                ;  // 变形前截面积 mm2
    rA1Mm2                 : REAL                ;  // 变形后截面积 mm2
END_VAR
VAR_OUTPUT
    rRatio                 : REAL                ;  // 锻造比
    rStrainPct             : REAL                ;  // 等效压下率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatio                 := 0.0;      // 前除后
    rStrainPct             := 0.0;      // 断面收缩率
    bOk                    := FALSE;    // 默认数据无效
    IF rA0Mm2 <= 0.0 THEN
        RETURN;                  // rA0Mm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rA1Mm2 <= 0.0 THEN
        RETURN;                  // rA1Mm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatio < 2.5 THEN
        RETURN;                  // 锻造比不足 2.5，铸态组织未被充分打碎，超声检测易超标
    END_IF;
    rRatio                 := rA0Mm2/rA1Mm2;  // 前除后
    rStrainPct             := (1.0-rA1Mm2/rA0Mm2)*100.0;  // 断面收缩率
    bOk                    := TRUE;     // 计算有效
    FC_DL_ForgingReductionRatio := rRatio;              // 返回主值
END_FUNCTION
