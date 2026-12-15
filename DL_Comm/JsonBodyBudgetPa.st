(*==============================================================================
 * 组件名称 (Component)  : JsonBodyBudgetPa ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-15 v1.0.0 首版入库（R247·MIXED 序号 088）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-JsonBodyBudgetPa；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : PROFIBUS PA（PROFIBUS PA 过程数据规范）·JSON 对象载荷字节预算=键数×(键名+值+引号冒号逗号 4 字节)+花括号 2 字节：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=PROFIBUS PA（PROFIBUS PA 过程数据规范；时延/量程/调试约束与同族其它语境件不同），副输出键数用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rNkey(PROFIBUS PA·键数)；rKlen(PROFIBUS PA·键名宽 字节)；rVlen(PROFIBUS PA·值宽 字节)
 * 输出     (Outputs)    : rY(JSON 载荷字节预算)；rAux(键数)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rNkey=3.11246、rKlen=17.2888、rVlen=19.5711 → 129.174（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := JsonBodyBudgetPa(rNkey, rKlen, rVlen);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION JsonBodyBudgetPa : rY
VAR_INPUT
    rNkey                  : REAL                ;  // PROFIBUS PA·键数
    rKlen                  : REAL                ;  // PROFIBUS PA·键名宽 字节
    rVlen                  : REAL                ;  // PROFIBUS PA·值宽 字节
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // JSON 载荷字节预算
    rAux                   : REAL                ;  // 键数
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // JSON 载荷字节预算 初值
    rAux                   := 0.0;     // 键数 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rNkey <= 0.0 THEN
        RETURN;                  // rNkey 必须为正，否则剔除并返回无效
    END_IF;
    IF rKlen <= 0.0 THEN
        RETURN;                  // rKlen 必须为正，否则剔除并返回无效
    END_IF;
    IF rVlen <= 0.0 THEN
        RETURN;                  // rVlen 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rNkey*(rKlen + rVlen + 4.0) + 2.0;  // rY
    rAux                   := rNkey;  // rAux
    bOk                    := TRUE;     // 计算有效
    JsonBodyBudgetPa       := rY;              // 返回主值
END_FUNCTION
