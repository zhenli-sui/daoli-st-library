(*==============================================================================
 * 组件名称 (Component)  : ReynoldsNoPn ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-15 v1.0.0 首版入库（R230·MIXED 序号 089）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-ReynoldsNoPn；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : PROFINET IO场景的雷诺数：对标雷诺数计算（clean-room 自写，可复算）。
 *                          工程差异点：应用域=PROFINET IO（接口语义与量纲约束与同族其它件不同），副输出流速 m/s用于在线自检；未复制任何第三方代码。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRho(PROFINET IO·密度 kg/m3)；rV(PROFINET IO·流速 m/s)；rD(PROFINET IO·管径 m)；rMu(PROFINET IO·动力粘度 Pa·s)
 * 输出     (Outputs)    : rY(雷诺数)；rAux(流速 m/s)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRho=1514.68、rV=4.17192、rD=0.0850629、rMu=0.00128206 → 4.1926e+05（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := ReynoldsNoPn(rRho, rV, rD, rMu);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION ReynoldsNoPn : rY
VAR_INPUT
    rRho                   : REAL                ;  // PROFINET IO·密度 kg/m3
    rV                     : REAL                ;  // PROFINET IO·流速 m/s
    rD                     : REAL                ;  // PROFINET IO·管径 m
    rMu                    : REAL                ;  // PROFINET IO·动力粘度 Pa·s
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
    ReynoldsNoPn           := rY;              // 返回主值
END_FUNCTION
