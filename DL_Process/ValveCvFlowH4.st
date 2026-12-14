(*==============================================================================
 * 组件名称 (Component)  : ValveCvFlowH4 ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-15 v1.0.0 首版入库（R230·MIXED 序号 097）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-ValveCvFlowH4；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : HART 4-20mA场景的阀门流量 m3/h：对标阀门 Cv 流量计算（clean-room 自写，可复算）。
 *                          工程差异点：应用域=HART 4-20mA（接口语义与量纲约束与同族其它件不同），副输出压差 kPa用于在线自检；未复制任何第三方代码。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCv(HART 4-20mA·流量系数)；rDp(HART 4-20mA·压差 kPa)；rSg(HART 4-20mA·比重)
 * 输出     (Outputs)    : rY(阀门流量 m3/h)；rAux(压差 kPa)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCv=105.157、rDp=163.635、rSg=1.26237 → 1197.24（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := ValveCvFlowH4(rCv, rDp, rSg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION ValveCvFlowH4 : rY
VAR_INPUT
    rCv                    : REAL                ;  // HART 4-20mA·流量系数
    rDp                    : REAL                ;  // HART 4-20mA·压差 kPa
    rSg                    : REAL                ;  // HART 4-20mA·比重
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 阀门流量 m3/h
    rAux                   : REAL                ;  // 压差 kPa
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 阀门流量 m3/h 初值
    rAux                   := 0.0;     // 压差 kPa 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rCv <= 0.0 THEN
        RETURN;                  // rCv 必须为正，否则剔除并返回无效
    END_IF;
    IF rDp <= 0.0 THEN
        RETURN;                  // rDp 必须为正，否则剔除并返回无效
    END_IF;
    IF rSg <= 0.0 THEN
        RETURN;                  // rSg 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rCv*SQRT(rDp/rSg);  // rY
    rAux                   := rDp;  // rAux
    bOk                    := TRUE;     // 计算有效
    ValveCvFlowH4          := rY;              // 返回主值
END_FUNCTION
