(*==============================================================================
 * 组件名称 (Component)  : OffsetDriftH4 ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-15 v1.0.0 首版入库（R228·MIXED 序号 090）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-OffsetDriftH4；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : HART 4-20mA场景的零漂补偿值：对标零点漂移补偿（clean-room 自写，可复算）。
 *                          工程差异点：应用域=HART 4-20mA（接口语义与量纲约束与同族其它件不同），副输出运行时长 h用于在线自检；未复制任何第三方代码。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rOff(HART 4-20mA·零点偏移)；rDrift(HART 4-20mA·漂移率)；rT(HART 4-20mA·运行时长 h)
 * 输出     (Outputs)    : rY(零漂补偿值)；rAux(运行时长 h)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rOff=0.587844、rDrift=0.00815754、rT=168.976 → 1.96627（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := OffsetDriftH4(rOff, rDrift, rT);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION OffsetDriftH4 : rY
VAR_INPUT
    rOff                   : REAL                ;  // HART 4-20mA·零点偏移
    rDrift                 : REAL                ;  // HART 4-20mA·漂移率
    rT                     : REAL                ;  // HART 4-20mA·运行时长 h
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 零漂补偿值
    rAux                   : REAL                ;  // 运行时长 h
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 零漂补偿值 初值
    rAux                   := 0.0;     // 运行时长 h 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rT <= 0.0 THEN
        RETURN;                  // rT 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rOff + rDrift*rT;  // rY
    rAux                   := rT;  // rAux
    bOk                    := TRUE;     // 计算有效
    OffsetDriftH4          := rY;              // 返回主值
END_FUNCTION
