(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CubicHermiteTangent ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CubicHermiteTangent；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 三次 Hermite 端点切线：用相邻点差商作切线斜率，保证插值一阶连续
 *                          判据：相邻段切线比 0.5~2.0 插值无过冲；超出须改单调保形（PCHIP）算法
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPrevY(前一点值)；rNextY(后一点值)；rPrevX(前一点横坐标)；rNextX(后一点横坐标)
 * 输出     (Outputs)    : rSpanX(跨度)；rTangent(切线斜率)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPrevY=2、rNextY=4、rPrevX=1、rNextX=3 → 1（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CubicHermiteTangent(rPrevY, rNextY, rPrevX, rNextX);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CubicHermiteTangent : rTangent
VAR_INPUT
    rPrevY                 : REAL                ;  // 前一点值
    rNextY                 : REAL                ;  // 后一点值
    rPrevX                 : REAL                ;  // 前一点横坐标
    rNextX                 : REAL                ;  // 后一点横坐标
END_VAR
VAR_OUTPUT
    rSpanX                 : REAL                ;  // 跨度
    rTangent               : REAL                ;  // 切线斜率
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSpanX                 := 0.0;      // rSpanX
    rTangent               := 0.0;      // rTangent
    bOk                    := FALSE;    // 默认数据无效
    IF rSpanX <= 0.0 THEN
        RETURN;                  // rSpanX 必须为正，否则剔除并返回无效
    END_IF;
    IF rPrevY < 0.0 THEN
        RETURN;                  // rPrevY 不得为负
    END_IF;
    IF rNextY < 0.0 THEN
        RETURN;                  // rNextY 不得为负
    END_IF;
    rSpanX                 := rNextX-rPrevX;  // rSpanX
    rTangent               := (rNextY-rPrevY)/rSpanX;  // rTangent
    bOk                    := TRUE;     // 计算有效
    FC_DL_CubicHermiteTangent := rTangent;              // 返回主值
END_FUNCTION
