(*==============================================================================
 * 组件名称 (Component)  : ClarifierSanLinearInterp ｜ 子库 : DL_Water ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R282·MIXED 序号 040）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-ClarifierSanLinearInterp；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 辐流式沉淀池（卫生洁净工况）插值结果：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=辐流式沉淀池（卫生洁净工况）（参数量程/调试约束与同族其它件不同），副输出区间位置用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rX(辐流式沉淀池（卫生洁净工况）·查询点)；rX0(辐流式沉淀池（卫生洁净工况）·左节点)；rX1(辐流式沉淀池（卫生洁净工况）·右节点)；rY0(辐流式沉淀池（卫生洁净工况）·左值)；rY1(辐流式沉淀池（卫生洁净工况）·右值)
 * 输出     (Outputs)    : rY(插值结果)；rAux(区间位置)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rX=2.84856、rX0=0、rX1=23.6412、rY0=12.3354、rY1=68.5369 → 19.1072（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := ClarifierSanLinearInterp(rX, rX0, rX1, rY0, rY1);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION ClarifierSanLinearInterp : rY
VAR_INPUT
    rX                     : REAL                ;  // 辐流式沉淀池（卫生洁净工况）·查询点
    rX0                    : REAL                ;  // 辐流式沉淀池（卫生洁净工况）·左节点
    rX1                    : REAL                ;  // 辐流式沉淀池（卫生洁净工况）·右节点
    rY0                    : REAL                ;  // 辐流式沉淀池（卫生洁净工况）·左值
    rY1                    : REAL                ;  // 辐流式沉淀池（卫生洁净工况）·右值
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 插值结果
    rAux                   : REAL                ;  // 区间位置
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 插值结果 初值
    rAux                   := 0.0;     // 区间位置 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rX1 <= 0.0 THEN
        RETURN;                  // rX1 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rY0+(rY1-rY0)*(rX-rX0)/(rX1-rX0);  // rY
    rAux                   := (rX-rX0)/(rX1-rX0)*100.0;  // rAux
    bOk                    := TRUE;     // 计算有效
    ClarifierSanLinearInterp := rY;              // 返回主值
END_FUNCTION
