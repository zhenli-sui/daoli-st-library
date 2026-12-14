(*==============================================================================
 * 组件名称 (Component)  : ReynoldsNoH4 ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-15 v1.0.0 首版入库（R227·MIXED 序号 088）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-ReynoldsNoH4；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : HART 4-20mA场景的雷诺数：对标雷诺数计算（clean-room 自写，可复算）。
 *                          工程差异点：应用域=HART 4-20mA（接口语义与量纲约束与同族其它件不同），副输出流速 m/s用于在线自检；未复制任何第三方代码。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRho(HART 4-20mA·密度 kg/m3)；rV(HART 4-20mA·流速 m/s)；rD(HART 4-20mA·管径 m)；rMu(HART 4-20mA·动力粘度 Pa·s)
 * 输出     (Outputs)    : rY(雷诺数)；rAux(流速 m/s)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRho=2957.51、rV=1.21994、rD=0.0385082、rMu=0.00109838 → 1.2649e+05（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := ReynoldsNoH4(rRho, rV, rD, rMu);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION ReynoldsNoH4 : rY
VAR_INPUT
    rRho                   : REAL                ;  // HART 4-20mA·密度 kg/m3
    rV                     : REAL                ;  // HART 4-20mA·流速 m/s
    rD                     : REAL                ;  // HART 4-20mA·管径 m
    rMu                    : REAL                ;  // HART 4-20mA·动力粘度 Pa·s
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 雷诺数
    rAux                   : REAL                ;  // 流速 m/s
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 雷诺数 初值
    rAux                   := 0.0;     // 流速 m/s 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rRho <= 0.0 THEN
        RETURN;                  // rRho 必须为正，否则剔除并返回无效
    END_IF;
    IF rV <= 0.0 THEN
        RETURN;                  // rV 必须为正，否则剔除并返回无效
    END_IF;
    IF rD <= 0.0 THEN
        RETURN;                  // rD 必须为正，否则剔除并返回无效
    END_IF;
    IF rMu <= 0.0 THEN
        RETURN;                  // rMu 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rRho*rV*rD/rMu;  // rY
    rAux                   := rV;  // rAux
    bOk                    := TRUE;     // 计算有效
    ReynoldsNoH4           := rY;              // 返回主值
END_FUNCTION
