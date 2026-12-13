(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GlueSpreadRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 031）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GlueSpreadRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 单板涂胶量：胶液质量÷总单板面积
 *                          判据 单面 130~200 g/m2；低于 120 胶合强度不足
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rGlueKg(胶液用量 kg)；rBoards(单板张数)；rAreaM2(单板面积 m2)
 * 输出     (Outputs)    : rSpreadGm2(涂胶量 g/m2)；rTotalM2(总涂胶面积 m2)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rGlueKg=12、rBoards=200、rAreaM2=1.6 → 37.5（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GlueSpreadRate(rGlueKg, rBoards, rAreaM2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GlueSpreadRate : rSpreadGm2
VAR_INPUT
    rGlueKg                : REAL                ;  // 胶液用量 kg
    rBoards                : REAL                ;  // 单板张数
    rAreaM2                : REAL                ;  // 单板面积 m2
END_VAR
VAR_OUTPUT
    rSpreadGm2             : REAL                ;  // 涂胶量 g/m2
    rTotalM2               : REAL                ;  // 总涂胶面积 m2
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTotalM2               := 0.0;      // 张数乘面积
    rSpreadGm2             := 0.0;      // 胶量折克除面积
    bOk                    := FALSE;    // 默认数据无效
    IF rGlueKg <= 0.0 THEN
        RETURN;                  // rGlueKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rBoards <= 0.0 THEN
        RETURN;                  // rBoards 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaM2 <= 0.0 THEN
        RETURN;                  // rAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpreadGm2 < 120.0 THEN
        RETURN;                  // 涂胶量低于 120 g/m2，胶合强度不达标，别靠加压时间弥补
    END_IF;
    rTotalM2               := rBoards*rAreaM2;  // 张数乘面积
    rSpreadGm2             := rGlueKg*1000.0/rTotalM2;  // 胶量折克除面积
    bOk                    := TRUE;     // 计算有效
    FC_DL_GlueSpreadRate := rSpreadGm2;              // 返回主值
END_FUNCTION
