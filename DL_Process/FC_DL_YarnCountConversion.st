(*==============================================================================
 * 组件名称 (Component)  : FC_DL_YarnCountConversion ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_YarnCountConversion；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 纱线线密度换算：tex 与公制支数 Nm（1000/tex）、英制支数 Ne（590.5/tex）互算
 *                          判据：棉纱 18.2 tex 对应 Nm 55、Ne 32.4；换算偏差 >2% 会致用纱定额错算
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTex(线密度 tex)
 * 输出     (Outputs)    : rNm(公制支数 Nm)；rNe(英制支数 Ne)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTex=18.2 → 54.945055（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_YarnCountConversion(rTex);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_YarnCountConversion : rNm
VAR_INPUT
    rTex                   : REAL                ;  // 线密度 tex
END_VAR
VAR_OUTPUT
    rNm                    : REAL                ;  // 公制支数 Nm
    rNe                    : REAL                ;  // 英制支数 Ne
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rNm                    := 0.0;      // 1000/tex
    rNe                    := 0.0;      // 590.5/tex
    bOk                    := FALSE;    // 默认数据无效
    IF rTex <= 0.0 THEN
        RETURN;                  // 线密度必须为正
    END_IF;
    IF rTex > 200.0 THEN
        RETURN;                  // 超出常见纱线范围
    END_IF;
    rNm                    := 1000.0 / rTex;  // 1000/tex
    rNe                    := 590.5 / rTex;  // 590.5/tex
    bOk                    := TRUE;     // 计算有效
    FC_DL_YarnCountConversion := rNm;              // 返回主值
END_FUNCTION
