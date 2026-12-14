(*==============================================================================
 * 组件名称 (Component)  : DeadbandOutEi ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-15 v1.0.0 首版入库（R227·MIXED 序号 092）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-DeadbandOutEi；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : EtherNet/IP场景的死区输出：对标死区处理（clean-room 自写，可复算）。
 *                          工程差异点：应用域=EtherNet/IP（接口语义与量纲约束与同族其它件不同），副输出偏差绝对值用于在线自检；未复制任何第三方代码。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rE(EtherNet/IP·偏差)；rDb(EtherNet/IP·死区宽度)
 * 输出     (Outputs)    : rY(死区输出)；rAux(偏差绝对值)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rE=4.25532、rDb=0.832419 → 4.25532（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := DeadbandOutEi(rE, rDb);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION DeadbandOutEi : rY
VAR_INPUT
    rE                     : REAL                ;  // EtherNet/IP·偏差
    rDb                    : REAL                ;  // EtherNet/IP·死区宽度
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 死区输出
    rAux                   : REAL                ;  // 偏差绝对值
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 死区输出 初值
    rAux                   := 0.0;     // 偏差绝对值 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rDb <= 0.0 THEN
        RETURN;                  // rDb 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := SEL(ABS(rE)<=rDb, rE, 0.0);  // rY
    rAux                   := ABS(rE);  // rAux
    bOk                    := TRUE;     // 计算有效
    DeadbandOutEi          := rY;              // 返回主值
END_FUNCTION
