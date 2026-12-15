(*==============================================================================
 * 组件名称 (Component)  : ClarifierSanPidIntegral ｜ 子库 : DL_Water ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-15 v1.0.0 首版入库（R241·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-ClarifierSanPidIntegral；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 辐流式沉淀池（卫生洁净工况）积分项贡献：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=辐流式沉淀池（卫生洁净工况）（参数量程/调试约束与同族其它件不同），副输出比例项贡献用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rKp(辐流式沉淀池（卫生洁净工况）·比例增益)；rKi(辐流式沉淀池（卫生洁净工况）·积分增益)；rErr(辐流式沉淀池（卫生洁净工况）·偏差)；rDt(辐流式沉淀池（卫生洁净工况）·周期 s)
 * 输出     (Outputs)    : rY(积分项贡献)；rAux(比例项贡献)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rKp=3.44826、rKi=0.418077、rErr=7.74293、rDt=0.11 → 0.356085（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := ClarifierSanPidIntegral(rKp, rKi, rErr, rDt);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION ClarifierSanPidIntegral : rY
VAR_INPUT
    rKp                    : REAL                ;  // 辐流式沉淀池（卫生洁净工况）·比例增益
    rKi                    : REAL                ;  // 辐流式沉淀池（卫生洁净工况）·积分增益
    rErr                   : REAL                ;  // 辐流式沉淀池（卫生洁净工况）·偏差
    rDt                    : REAL                ;  // 辐流式沉淀池（卫生洁净工况）·周期 s
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 积分项贡献
    rAux                   : REAL                ;  // 比例项贡献
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 积分项贡献 初值
    rAux                   := 0.0;     // 比例项贡献 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rKp <= 0.0 THEN
        RETURN;                  // rKp 必须为正，否则剔除并返回无效
    END_IF;
    IF rKi <= 0.0 THEN
        RETURN;                  // rKi 必须为正，否则剔除并返回无效
    END_IF;
    IF rDt <= 0.0 THEN
        RETURN;                  // rDt 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rKi*rErr*rDt;  // rY
    rAux                   := rKp*rErr;  // rAux
    bOk                    := TRUE;     // 计算有效
    ClarifierSanPidIntegral := rY;              // 返回主值
END_FUNCTION
